import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:aiub_one/core/storage/secure_store.dart';
import 'package:aiub_one/features/portal/data/page_reader.dart';
import 'package:aiub_one/features/portal/data/portal_bars_script.dart';
import 'package:aiub_one/features/portal/data/portal_files.dart';
import 'package:aiub_one/features/portal/data/portal_plus.dart';
import 'package:aiub_one/features/portal/data/portal_theme.dart';
import 'package:aiub_one/features/portal/data/session_keeper.dart';
import 'package:aiub_one/features/portal/domain/navigation_policy.dart';
import 'package:aiub_one/features/portal/domain/portal_look.dart';
import 'package:aiub_one/features/portal/domain/portal_state.dart';
import 'package:aiub_one/features/portal/presentation/portal_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' hide pumpEventQueue;
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'support/fake_webview.dart';

const home = 'https://portal.aiub.edu/Student';
const login = 'https://portal.aiub.edu/Login?ReturnUrl=%2FStudent';
const loginFacts = '{"login":true,"path":"/Login","out":false,"links":[]}';
const studentFacts =
    '{"login":false,"path":"/Student","out":true,'
    '"links":[["A page","https://portal.aiub.edu/Student/A","Academics"],'
    '["My Profile","https://portal.aiub.edu/Student/Home/Profile",""],'
    '["Elsewhere","https://example.com/",""]],"bell":true}';

class MemoryStore implements SecureStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

class FakeUi implements PortalUi {
  final outside = <Uri>[];
  final messages = <String>[];
  final files = <File>[];
  @override
  Future<void> alert(String message) async {}
  @override
  Future<bool> confirm(String message) async => true;
  @override
  Future<String?> prompt(String message, String? initial) async => null;
  @override
  Future<void> openOutside(Uri uri) async => outside.add(uri);
  @override
  Future<List<String>> chooseFiles({
    required bool many,
    required List<String> types,
  }) async => const [];
  @override
  void notify(String message) => messages.add(message);
  @override
  void fileReady(File file) => files.add(file);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('navigation policy', () {
    NavigationAction go(String url, {bool main = true}) =>
        NavigationPolicy.decide(url, isMainFrame: main);

    test('keeps the portal and AIUB sign-in hosts inside', () {
      expect(go(home), isA<OpenInside>());
      expect(go('https://login.aiub.edu/x'), isA<OpenInside>());
    });

    test('upgrades plain HTTP', () {
      final action = go('http://portal.aiub.edu/Student?a=1');
      expect(
        (action as OpenSecurely).uri.toString(),
        'https://portal.aiub.edu/Student?a=1',
      );
    });

    test('sends every other site outside', () {
      for (final url in [
        'http://www.aiub.edu',
        'https://aiub.edu/x',
        'https://example.com',
        'https://portal.aiub.edu.evil.com/',
        'https://evilaiub.edu/',
        'https://portal.aiub.edu:8443/',
        'mailto:a@b.c',
      ]) {
        expect(go(url), isA<OpenOutside>(), reason: url);
      }
    });

    test('is not fooled by capitals or lookalike hosts', () {
      expect(go('HTTPS://PORTAL.AIUB.EDU/Student'), isA<OpenInside>());
      expect(go('JavaScript:alert(1)'), isA<Refuse>());
      for (final url in [
        'https://portal-aiub.edu/',
        'https://portal.aiub.edu.bd/',
        'https://example.com/portal.aiub.edu',
        'https://example.com/?next=https://portal.aiub.edu',
      ]) {
        expect(go(url), isA<OpenOutside>(), reason: url);
      }
    });

    test('refuses addresses that could run code or read files', () {
      for (final url in [
        'javascript:alert(1)',
        'file:///etc/hosts',
        'content://x/y',
        'data:text/html,x',
        'intent://x#Intent;end',
        'https://portal.aiub.edu@evil.com/',
      ]) {
        expect(go(url), isA<Refuse>(), reason: url);
      }
      expect(go('http://example.com/f', main: false), isA<Refuse>());
      expect(go('https://example.com/f', main: false), isA<OpenInside>());
    });
  });

  group('page reader', () {
    test('reads both platforms and drops links to other sites', () {
      for (final raw in [studentFacts, jsonEncode(studentFacts)]) {
        final facts = PageReader.parse(raw);
        expect(facts.session, SessionStatus.signedIn);
        expect(facts.links.map((l) => l.title), ['A page', 'My Profile']);
        expect(facts.links.first.group, 'Academics');
        expect(facts.notifications, isTrue);
      }
    });

    test('knows the login page, and admits when it knows nothing', () {
      expect(PageReader.parse(loginFacts).session, SessionStatus.signedOut);
      for (final odd in ['{}', 'null', '<html>', null, 7]) {
        expect(PageReader.parse(odd).session, SessionStatus.unknown);
      }
    });
  });

  test('groups menu links under their headings, in order', () {
    PortalLink link(String title, String group) => PortalLink(
      title,
      Uri.parse('https://portal.aiub.edu/Student/$title'),
      group: group,
    );
    final groups = PortalState(
      links: [
        link('Courses', 'Academics'),
        link('Profile', ''),
        link('Search', 'Library'),
        link('Financials', 'Academics'),
      ],
    ).linkGroups;
    expect(groups.keys, ['Academics', '', 'Library']);
    expect(groups['Academics']!.map((l) => l.title), ['Courses', 'Financials']);
    expect(const PortalState().linkGroups, isEmpty);
  });

  group('page look', () {
    test('never hides, shows or blocks anything', () {
      for (final (look, dark) in [
        for (final look in [PortalLook.portalPlus, PortalLook.aiubOne])
          for (final dark in [false, true]) (look, dark),
      ]) {
        final css = PortalTheme.css(look, dark: dark);
        expect(
          css,
          isNot(
            matches(
              RegExp(
                r'[{;](display|visibility|pointer-events|content|z-index|overflow)\s*:',
              ),
            ),
          ),
        );
        for (final line in css.trim().split('\n')) {
          expect(line, startsWith('html[data-aiub-one]'));
        }
      }
    });

    test('the Portal+ bundle has no CAPTCHA solver', () {
      final script = File(PortalPlus.asset).readAsStringSync();
      expect(script, contains('__portalPlus'));
      expect(
        script,
        isNot(contains(RegExp('tesseract|captcha', caseSensitive: false))),
      );
    });

    test('can be taken off again', () {
      expect(PortalTheme.script(PortalLook.original), contains('(null)'));
    });
  });

  group('files', () {
    String name(String disposition, String type, String url) =>
        PortalFiles.fileName(
          disposition: disposition,
          type: type,
          uri: Uri.parse(url),
        );

    test('gives safe names', () {
      expect(
        name('attachment; filename="Grade Report.pdf"', '', 'https://x/y'),
        'Grade Report.pdf',
      );
      expect(
        name(
          "attachment; filename=a.txt; filename*=UTF-8''r%C3%A9.pdf",
          '',
          'https://x/y',
        ),
        'ré.pdf',
      );
      expect(
        name(
          'attachment; filename="../../etc/pass:wd"',
          'text/plain',
          'https://x/y',
        ),
        'pass_wd.txt',
      );
      expect(name('', 'application/pdf', 'https://x/Get?id=3'), 'Get.pdf');
      expect(
        name('', 'application/pdf', 'blob:https://x/1-2'),
        'portal-file.pdf',
      );
    });

    test('shortens a long name but keeps its ending', () {
      final long = name(
        'attachment; filename="${'a' * 300}.pdf"',
        'application/pdf',
        'https://x/y',
      );
      expect(long, hasLength(100));
      expect(long, endsWith('.pdf'));
    });

    test('always finds some name', () {
      expect(name('', '', 'https://x'), 'portal-file');
      expect(
        name('attachment; filename="..."', '', 'https://x/y'),
        'portal-file',
      );
      expect(name('attachment', 'image/png', 'https://x/pic'), 'pic.png');
    });

    Future<(DownloadResult, Directory)> run(Map<String, Object> info) async {
      final dir = await Directory.systemTemp.createTemp('aiub');
      addTearDown(() => dir.delete(recursive: true));
      final data = info['data'] as String? ?? '';
      final result = await PortalFiles(directory: () async => dir).download(
        Uri.parse('https://portal.aiub.edu/f'),
        (script) async {
          final part = RegExp(r'substr\((\d+),(\d+)\)').firstMatch(script);
          if (part == null) return jsonEncode({...info, 'len': data.length});
          final from = int.parse(part[1]!);
          final to = from + int.parse(part[2]!);
          return jsonEncode({
            'd': data.substring(from, to > data.length ? data.length : to),
          });
        },
        poll: Duration.zero,
        timeout: Duration.zero,
      );
      return (result, dir);
    }

    test('joins a large file exactly', () async {
      final bytes = List.generate(900001, (i) => i * 7 % 256);
      final (result, _) = await run({
        's': 'ready',
        'type': 'application/pdf',
        'data': base64Encode(bytes),
      });
      final file = (result as Downloaded).file;
      expect(file.path, endsWith('f.pdf'));
      expect(listEquals(await file.readAsBytes(), bytes), isTrue);
    });

    test('refuses apps and scripts, and spots ordinary pages', () async {
      final (bad, dir) = await run({
        's': 'ready',
        'disp': 'attachment; filename=x.apk',
        'data': 'AAAA',
      });
      expect(bad, isA<DownloadFailed>());
      expect(dir.listSync(), isEmpty);
      expect((await run({'s': 'page'})).$1, isA<NotAFile>());
      expect((await run({'s': 'busy'})).$1, isA<DownloadFailed>());
    });
  });

  group('controller', () {
    late FakeWebViewPlatform platform;
    late ProviderContainer container;
    late MemoryStore store;
    late FakeUi ui;
    var online = false;

    PortalController portal() => container.read(portalProvider.notifier);
    PortalState state() => container.read(portalProvider);

    Future<void> start({bool apple = false, bool keep = true}) async {
      container = ProviderContainer(
        overrides: [
          sessionKeeperProvider.overrideWithValue(
            SessionKeeper(store, needed: apple),
          ),
          portalPlusProvider.overrideWith((ref) => fakePortalPlus),
          portalFilesProvider.overrideWithValue(
            PortalFiles(directory: () async => throw 'none'),
          ),
          reachableProvider.overrideWithValue(() async => online),
        ],
      );
      addTearDown(container.dispose);
      portal().ui = ui;
      await portal().start(keepSession: keep);
    }

    setUp(() {
      WebViewPlatform.instance = platform = FakeWebViewPlatform();
      store = MemoryStore();
      ui = FakeUi();
      online = false;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
    });

    test('opens the portal and lets it decide who is signed in', () async {
      await start();
      expect(platform.web.loads, [home]);
      expect(state().session, SessionStatus.unknown);
      expect(state().opened, isFalse);

      await platform.web.show(login, facts: loginFacts);
      expect(state().session, SessionStatus.signedOut);
      expect(state().sessionEnded, isFalse);
      expect(state().opened, isTrue);

      await platform.web.show(home, facts: studentFacts);
      expect(state().session, SessionStatus.signedIn);
      expect(state().links.first.title, 'A page');
    });

    test('hides the portal menu rows only once its links are known', () async {
      await start();
      final web = platform.web;
      final hide = PortalBars.script(hide: true);
      Future<bool> hidden(String url, String facts) async {
        web.scripts.clear();
        await web.show(url, facts: facts);
        return web.scripts.contains(hide);
      }

      const noLinks = '{"login":false,"path":"/Student","out":true}';
      final portal = container.read(portalProvider.notifier);
      await portal.setLook(
        PortalLook.portalPlus,
        dark: false,
        background: const Color(0xffffffff),
      );
      expect(await hidden(home, studentFacts), isTrue);
      expect(await hidden(home, noLinks), isFalse);
      expect(await hidden(home, '{}'), isFalse);
      expect(await hidden(login, loginFacts), isFalse);
      await portal.setLook(
        PortalLook.original,
        dark: false,
        background: const Color(0xffffffff),
      );
      expect(await hidden(home, studentFacts), isFalse);
    });

    test(
      'runs Portal+ once on student pages, and only with that look',
      () async {
        Future<int> runs(String url, String facts) async {
          platform.web.scripts.clear();
          await platform.web.show(url, facts: facts);
          return platform.web.scripts.where((s) => s == fakePortalPlus).length;
        }

        Future<void> choose(PortalLook look) => portal().setLook(
          look,
          dark: false,
          background: const Color(0xFFFFFFFF),
        );

        await start();
        expect(await runs(home, studentFacts), 0);
        await choose(PortalLook.portalPlus);
        await pumpEventQueue();
        expect(platform.web.scripts, contains(fakePortalPlus));
        expect(await runs(home, studentFacts), 1);
        expect(await runs(login, loginFacts), 0);
        await choose(PortalLook.original);
        expect(platform.web.reloads, 0);
        expect(await runs(home, studentFacts), 0);
      },
    );

    test('says when the portal ends a session', () async {
      await start();
      await platform.web.show(home, facts: studentFacts);
      await platform.web.show(login, facts: loginFacts);
      expect(state().sessionEnded, isTrue);
      expect(state().links, isEmpty);
    });

    test("stays quiet after the portal's own logout link", () async {
      await start();
      await platform.web.show(home, facts: studentFacts);
      await platform.web.tap('https://portal.aiub.edu/Login/Logout');
      await platform.web.show('https://portal.aiub.edu/', facts: loginFacts);
      expect(state().session, SessionStatus.signedOut);
      expect(state().sessionEnded, isFalse);
    });

    test('keeps other sites out', () async {
      await start();
      final web = platform.web;
      expect(await web.tap('https://example.com/'), NavigationDecision.prevent);
      expect(ui.outside.single.host, 'example.com');
      expect(
        await web.tap('http://portal.aiub.edu/Student/A'),
        NavigationDecision.prevent,
      );
      expect(web.loads.last, 'https://portal.aiub.edu/Student/A');
      // A form that posts elsewhere never asks first.
      web.delegate.started!('https://example.com/steal');
      await pumpEventQueue();
      expect(web.loads.last, home);
    });

    test(
      'treats a repeated Android request as a download, not a loop',
      () async {
        await start();
        await platform.web.show(home, facts: studentFacts);
        const file = 'https://portal.aiub.edu/Student/File';
        expect(await platform.web.tap(file), NavigationDecision.navigate);
        expect(await platform.web.tap(file), NavigationDecision.prevent);
        // After a page has appeared, the same address is a normal visit.
        expect(await platform.web.tap(file), NavigationDecision.navigate);
        await platform.web.show(file, facts: studentFacts);
        expect(await platform.web.tap(file), NavigationDecision.navigate);
      },
    );

    test('shows a lost connection and recovers by itself', () async {
      await start();
      final web = platform.web;
      web.delegate.error!(
        WebResourceError(
          errorCode: -2,
          description: '',
          errorType: WebResourceErrorType.hostLookup,
          isForMainFrame: true,
        ),
      );
      web.delegate.finished!(home);
      await pumpEventQueue();
      expect(state().problem, PortalProblem.offline);
      expect(state().opened, isTrue);

      portal().onResumed();
      await pumpEventQueue();
      expect(web.loads, hasLength(1));
      online = true;
      portal().onResumed();
      await pumpEventQueue();
      expect(web.loads, [home, home]);
      await web.show(home, facts: studentFacts);
      expect(state().problem, isNull);
    });

    test('ignores errors of parts of a page', () async {
      await start();
      await platform.web.show(home, facts: studentFacts);
      platform.web.delegate.error!(
        WebResourceError(
          errorCode: -2,
          description: '',
          errorType: WebResourceErrorType.hostLookup,
          isForMainFrame: false,
        ),
      );
      expect(state().problem, isNull);
    });

    test('never accepts an invalid certificate', () async {
      await start();
      final error = FakeSslError();
      platform.web.delegate.ssl!(error);
      await pumpEventQueue();
      expect(error.cancelled, isTrue);
      expect(error.proceeded, isFalse);
      expect(state().problem, PortalProblem.insecure);
    });

    test('signs out at the portal and leaves nothing behind', () async {
      await start(apple: true);
      platform.cookies.jar.add(
        const WebViewCookie(name: 's', value: 'v', domain: 'portal.aiub.edu'),
      );
      await platform.web.show(home, facts: studentFacts);
      expect(store.values, isNotEmpty);
      final first = platform.web;

      final done = portal().signOut();
      await pumpEventQueue();
      expect(first.loads.last, 'https://portal.aiub.edu/Login/Logout');
      expect(state().signingOut, isTrue);
      await first.show('https://portal.aiub.edu/', facts: loginFacts);

      expect(await done, isTrue);
      expect(store.values, isEmpty);
      expect(platform.cookies.cleared, 1);
      expect(platform.web, isNot(same(first)));
      expect(platform.web.loads, [home]);
      expect(state().session, SessionStatus.signedOut);
      expect(state().signingOut, isFalse);
    });

    test('hands iOS its session back unchanged', () async {
      const cookie = WebViewCookie(
        name: 's',
        value: 'a=b==',
        domain: 'portal.aiub.edu',
      );
      await start(apple: true);
      platform.cookies.jar.add(cookie);
      await platform.web.show(home, facts: studentFacts);

      // The next launch starts with an empty jar.
      WebViewPlatform.instance = platform = FakeWebViewPlatform();
      await start(apple: true);
      expect(platform.cookies.jar.single.value, cookie.value);

      // The portal no longer accepts it, so the copy goes too.
      await platform.web.show(login, facts: loginFacts);
      expect(store.values, isEmpty);
    });

    test('keeps no session copy on Android, or when switched off', () async {
      platform.cookies.jar.add(
        const WebViewCookie(name: 's', value: 'v', domain: 'portal.aiub.edu'),
      );
      await start();
      await platform.web.show(home, facts: studentFacts);
      expect(store.values, isEmpty);

      await start(apple: true, keep: false);
      await platform.web.show(home, facts: studentFacts);
      expect(store.values, isEmpty);
    });
  });
}
