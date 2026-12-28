import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/storage/secure_store.dart';

/// Keeps the portal's session cookies between launches on iOS.
///
/// The portal's cookies have no expiry date. Android's WebView writes such
/// cookies to its own private storage, so there is nothing to do there. iOS
/// drops them when the app closes, so they are copied unchanged into the
/// Keychain and handed back at the next launch. The portal still decides
/// whether the session is valid.
///
/// Limit: the plugin cannot set the HttpOnly flag on a cookie it hands back.
class SessionKeeper {
  SessionKeeper(this._store, {bool? needed})
    : needed = needed ?? defaultTargetPlatform == TargetPlatform.iOS;

  final SecureStore _store;
  final bool needed;

  static const storageKey = 'portal_session';
  static final _origin = Uri.https(AppConfig.portalHost, '/');

  Future<void> save() async {
    if (!needed) return;
    try {
      final cookies = await WebViewCookieManager().getCookies(domain: _origin);
      if (cookies.isEmpty) return;
      await _store.write(
        storageKey,
        jsonEncode([
          for (final c in cookies)
            {
              'name': c.name,
              'value': c.value,
              'domain': c.domain,
              'path': c.path,
            },
        ]),
      );
    } on Object {
      // The student signs in again next time.
    }
  }

  Future<void> restore() async {
    if (!needed) return;
    try {
      final raw = await _store.read(storageKey);
      if (raw == null) return;
      final manager = WebViewCookieManager();
      final present = {
        for (final c in await manager.getCookies(domain: _origin)) c.name,
      };
      for (final c in (jsonDecode(raw) as List).cast<Map<String, dynamic>>()) {
        if (present.contains(c['name'])) continue;
        await manager.setCookie(
          WebViewCookie(
            name: c['name'] as String,
            value: c['value'] as String,
            domain: c['domain'] as String,
            path: c['path'] as String,
          ),
        );
      }
    } on Object {
      await clear();
    }
  }

  Future<void> clear() async {
    try {
      await _store.delete(storageKey);
    } on Object {
      // Nothing readable is left to delete.
    }
  }
}

final sessionKeeperProvider = Provider<SessionKeeper>(
  (ref) => SessionKeeper(ref.watch(secureStoreProvider)),
);
