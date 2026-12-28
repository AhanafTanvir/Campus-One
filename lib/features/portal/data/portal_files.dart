import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'page_reader.dart';

/// Runs a script in the page on screen and returns its result.
typedef RunScript = Future<Object?> Function(String script);

sealed class DownloadResult {
  const DownloadResult();
}

class Downloaded extends DownloadResult {
  const Downloaded(this.file);

  final File file;
}

/// The address leads to a normal page, not to a file.
class NotAFile extends DownloadResult {
  const NotAFile();
}

class DownloadFailed extends DownloadResult {
  const DownloadFailed(this.message);

  final String message;
}

/// Saves files from the portal.
///
/// The page itself fetches the file, so the WebView adds its own cookies and
/// the app never has to read them.
class PortalFiles {
  PortalFiles({Future<Directory> Function()? directory})
    : _temporary = directory ?? getTemporaryDirectory;

  final Future<Directory> Function() _temporary;

  static const maxBytes = 40 * 1024 * 1024;
  static const _chunk = 512 * 1024;
  static const _slot = 'window.__aiubOneFile';

  /// Files that could run code when opened.
  static const _unsafe = {
    'apk', 'apks', 'xapk', 'aab', 'exe', 'msi', 'bat', 'cmd', 'com', 'scr', //
    'ps1', 'vbs', 'js', 'jar', 'sh', 'html', 'htm', 'xhtml', 'svg', 'dex',
  };

  static const _extensions = {
    'application/pdf': 'pdf',
    'application/msword': 'doc',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
        'docx',
    'application/vnd.ms-excel': 'xls',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet': 'xlsx',
    'application/vnd.ms-powerpoint': 'ppt',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation':
        'pptx',
    'application/zip': 'zip',
    'text/csv': 'csv',
    'text/plain': 'txt',
    'image/jpeg': 'jpg',
    'image/png': 'png',
  };

  Future<DownloadResult> download(
    Uri uri,
    RunScript run, {
    Duration timeout = const Duration(minutes: 2),
    Duration poll = const Duration(milliseconds: 300),
  }) async {
    try {
      await run(_startScript(uri));
      final deadline = DateTime.now().add(timeout);
      Map<String, dynamic> info;
      while (true) {
        info = PageReader.decode(
          await run(
            '(function(){var f=$_slot;return JSON.stringify(f?{s:f.s,type:f.type,'
            'disp:f.disp,url:f.url,len:f.data?f.data.length:0}:{s:"gone"})})()',
          ),
        );
        if (info['s'] != 'busy') break;
        if (DateTime.now().isAfter(deadline)) {
          return const DownloadFailed('The download took too long. Try again.');
        }
        await Future<void>.delayed(poll);
      }
      switch (info['s']) {
        case 'page':
          return const NotAFile();
        case 'big':
          return const DownloadFailed('This file is too large to open here.');
        case 'ready':
          break;
        default:
          return const DownloadFailed('Could not download this file.');
      }

      final name = fileName(
        disposition: '${info['disp'] ?? ''}',
        type: '${info['type'] ?? ''}',
        uri: Uri.tryParse('${info['url'] ?? uri}') ?? uri,
      );
      if (_unsafe.contains(name.split('.').last.toLowerCase())) {
        return const DownloadFailed(
          'This type of file cannot be opened safely.',
        );
      }
      final folder = await _folder();
      await folder.create(recursive: true);
      final file = File('${folder.path}/$name');
      final sink = file.openWrite();
      try {
        final length = (info['len'] as num).toInt();
        // Each piece is a multiple of four characters, so it decodes alone.
        for (var at = 0; at < length; at += _chunk) {
          final piece = PageReader.decode(
            await run('JSON.stringify({d:$_slot.data.substr($at,$_chunk)})'),
          )['d'];
          sink.add(base64Decode(piece as String));
        }
      } finally {
        await sink.close();
      }
      return Downloaded(file);
    } on Object {
      return const DownloadFailed('Could not download this file.');
    } finally {
      try {
        await run('delete $_slot; true');
      } on Object {
        // The page is gone, and its data with it.
      }
    }
  }

  /// Removes every downloaded file from the app's private folder.
  Future<void> clear() async {
    try {
      final folder = await _folder();
      if (folder.existsSync()) await folder.delete(recursive: true);
    } on Object {
      // The system clears this folder by itself too.
    }
  }

  Future<Directory> _folder() async =>
      Directory('${(await _temporary()).path}/portal_files');

  static String _startScript(Uri uri) =>
      '''
(function (url) {
  var f = $_slot = { s: 'busy' };
  fetch(url, { credentials: 'same-origin' }).then(function (r) {
    if (!r.ok) throw 0;
    f.type = (r.headers.get('content-type') || '').split(';')[0].trim();
    f.disp = r.headers.get('content-disposition') || '';
    f.url = r.url;
    if (f.type === 'text/html' && !/attachment/i.test(f.disp)) { f.s = 'page'; return; }
    if (+r.headers.get('content-length') > $maxBytes) { f.s = 'big'; return; }
    return r.blob().then(function (b) {
      if (b.size > $maxBytes) { f.s = 'big'; return; }
      var reader = new FileReader();
      reader.onload = function () {
        f.data = reader.result.slice(reader.result.indexOf(',') + 1);
        f.s = 'ready';
      };
      reader.onerror = function () { f.s = 'failed'; };
      reader.readAsDataURL(b);
    });
  }).catch(function () { f.s = 'failed'; });
  return true;
})(${jsonEncode(uri.toString())})''';

  /// A safe name for the file, from what the server sent.
  static String fileName({
    required String disposition,
    required String type,
    required Uri uri,
  }) {
    String? name;
    final encoded = RegExp(
      "filename\\*\\s*=\\s*[\\w-]*'[^']*'([^;]+)",
      caseSensitive: false,
    ).firstMatch(disposition)?[1];
    if (encoded != null) {
      try {
        name = Uri.decodeComponent(encoded.trim());
      } on Object {
        // Falls back to the plain name.
      }
    }
    name ??= RegExp(
      'filename\\s*=\\s*("([^"]*)"|[^;]+)',
      caseSensitive: false,
    ).firstMatch(disposition)?.let((m) => m[2] ?? m[1])?.trim();
    if ((name == null || name.isEmpty) &&
        uri.scheme != 'blob' &&
        uri.pathSegments.isNotEmpty) {
      name = uri.pathSegments.last;
    }
    name = (name ?? '')
        .split(RegExp(r'[/\\]'))
        .last
        .replaceAll(RegExp(r'[\x00-\x1f\x7f<>:"|?*]'), '_')
        .replaceAll(RegExp(r'^[.\s]+|[.\s]+$'), '');
    if (name.isEmpty) name = 'portal-file';
    if (!RegExp(r'\.[A-Za-z0-9]{1,8}$').hasMatch(name)) {
      if (_extensions[type.toLowerCase()] case final extension?) {
        name = '$name.$extension';
      }
    }
    return name.length <= 100 ? name : name.substring(name.length - 100);
  }
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

final portalFilesProvider = Provider<PortalFiles>((ref) => PortalFiles());
