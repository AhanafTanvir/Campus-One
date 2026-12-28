import 'package:aiub_one/app.dart';
import 'package:aiub_one/core/storage/preferences.dart';
import 'package:aiub_one/features/app_lock/app_lock.dart';
import 'package:aiub_one/features/app_lock/biometric_service.dart';
import 'package:aiub_one/features/portal/data/portal_bars_script.dart';
import 'package:aiub_one/features/portal/data/portal_files.dart';
import 'package:aiub_one/features/portal/data/portal_plus.dart';
import 'package:aiub_one/features/portal/data/session_keeper.dart';
import 'package:aiub_one/features/portal/presentation/portal_loader.dart';
import 'package:aiub_one/features/portal/presentation/portal_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' hide pumpEventQueue;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'portal_test.dart'
    show MemoryStore, home, login, loginFacts, studentFacts;
import 'support/fake_webview.dart';

class FakeBiometrics implements BiometricService {
  bool answer = false;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<bool> authenticate(String reason) async => answer;
}

void main() {
  late FakeWebViewPlatform platform;
  late FakeBiometrics biometrics;
  var now = DateTime(2026);

  Future<void> open(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    WebViewPlatform.instance = platform = FakeWebViewPlatform();
    biometrics = FakeBiometrics();
    now = DateTime(2026);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues(prefs);
    final stored = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(stored),
          biometricServiceProvider.overrideWithValue(biometrics),
          clockProvider.overrideWithValue(() => now),
          sessionKeeperProvider.overrideWithValue(
            SessionKeeper(MemoryStore(), needed: false),
          ),
          portalPlusProvider.overrideWith((ref) => fakePortalPlus),
          portalFilesProvider.overrideWithValue(
            PortalFiles(directory: () async => throw 'none'),
          ),
        ],
        child: const AiubOneApp(),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> show(WidgetTester tester, String url, String facts) async {
    await platform.web.show(url, facts: facts);
    await tester.pumpAndSettle();
  }

  testWidgets('opens the real portal behind the splash', (tester) async {
    await open(tester);
    expect(find.byType(PortalSplash), findsOneWidget);
    expect(platform.web.loads, [home]);
    await show(tester, login, loginFacts);
    expect(find.byType(PortalSplash), findsNothing);
    expect(find.byKey(const Key('web')), findsOneWidget);
    expect(find.text('Connected • Not signed in'), findsOneWidget);
    // The app has no login form of its own.
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('the menu lists only what the portal offers', (tester) async {
    await open(tester);
    await show(tester, login, loginFacts);
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sign in to the portal first'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await show(tester, home, studentFacts);
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Elsewhere'), findsNothing);
    for (final item in [
      'Notifications',
      'AIUB Notices',
      'Academics',
      'My Profile',
      'Sign Out',
    ]) {
      expect(find.text(item), findsOneWidget, reason: item);
    }
    await tester.tap(find.text('A page'));
    // The loading bar keeps moving, so this cannot wait for everything to stop.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(platform.web.loads.last, 'https://portal.aiub.edu/Student/A');
  });

  testWidgets('the menu opens notifications and asks before signing out', (
    tester,
  ) async {
    await open(tester);
    await show(tester, home, studentFacts);
    final asked = <String>[];
    platform.web.answer = (script) {
      asked.add(script);
      return script == PortalBars.unread ? '7' : 'true';
    };
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('7'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('7 new')), findsOneWidget);
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(asked.last, contains('aiub-one-shade'));

    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(platform.web.loads, [home]);
  });

  testWidgets('pulling down at the top refreshes, sideways does not', (
    tester,
  ) async {
    await open(tester);
    await show(tester, home, studentFacts);
    Future<void> drag(Offset by) async {
      final finger = await tester.startGesture(const Offset(200, 200));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(by / 10);
        await tester.pump();
      }
      await finger.up();
      await tester.pump();
    }

    await drag(const Offset(200, 40));
    await drag(const Offset(0, 80));
    expect(platform.web.reloads, 0);
    await drag(const Offset(0, 220));
    expect(platform.web.reloads, 1);
  });

  testWidgets('system back goes back in the portal first', (tester) async {
    await open(tester);
    platform.web.hasBack = true;
    await show(tester, home, studentFacts);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(platform.web.backs, 1);
  });

  testWidgets('a lost connection offers a retry', (tester) async {
    await open(tester);
    platform.web.delegate.error!(
      WebResourceError(
        errorCode: -8,
        description: '',
        errorType: WebResourceErrorType.timeout,
        isForMainFrame: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('The portal is taking too long'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(platform.web.loads, [home, home]);
  });

  testWidgets('looks like an app: a loader, and a way back on inner pages', (
    tester,
  ) async {
    await open(tester);
    await show(tester, home, studentFacts);
    expect(find.byType(PortalLoader), findsNothing);
    for (final label in ['Refresh', 'Back', 'Forward']) {
      expect(find.bySemanticsLabel(label), findsNothing);
    }

    const inner = 'https://portal.aiub.edu/Student/Course';
    platform.web.hasBack = true;
    await platform.web.tap('$home#top');
    await tester.pump();
    expect(find.byType(PortalLoader), findsNothing);
    await platform.web.tap(inner);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(PortalLoader), findsOneWidget);
    await show(tester, inner, studentFacts);
    expect(find.byType(PortalLoader), findsNothing);
    await tester.tap(find.bySemanticsLabel('Back'));
    expect(platform.web.backs, 1);
  });

  testWidgets('a page that never finishes is not covered forever', (
    tester,
  ) async {
    await open(tester);
    await show(tester, home, studentFacts);
    await platform.web.tap('https://portal.aiub.edu/Student/Course');
    await tester.pump();
    await tester.pump(LoadingCover.atMost);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(PortalLoader), findsNothing);
  });

  testWidgets('the biometric lock hides the portal', (tester) async {
    await open(tester, prefs: {PrefKeys.biometricLock: true});
    await platform.web.show(home, facts: studentFacts);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('AIUB One is locked'), findsOneWidget);
    expect(find.byKey(const Key('web')), findsNothing);
    biometrics.answer = true;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('web')), findsOneWidget);
  });

  testWidgets('the portal style can be chosen, and is remembered', (
    tester,
  ) async {
    await open(tester);
    await show(tester, home, studentFacts);
    expect(platform.web.scripts, contains(fakePortalPlus));
    expect(platform.web.scripts.first, contains('#2563eb'));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    // Only loading again brings the portal's own page back.
    expect(platform.web.reloads, 1);
    platform.web.scripts.clear();
    await show(tester, home, studentFacts);
    final showRows = PortalBars.script(hide: false);
    expect(platform.web.scripts, contains(showRows));
    expect(
      platform.web.scripts.where((s) => s != showRows),
      everyElement(contains('(null)')),
    );
    final stored = await SharedPreferences.getInstance();
    expect(stored.getString(PrefKeys.portalLook), 'original');
  });

  for (final (name, size, scale) in [
    ('small phone, large text', const Size(320, 568), 2.0),
    ('tablet', const Size(1024, 768), 1.0),
  ]) {
    testWidgets('fits a $name', (tester) async {
      await open(tester, size: size, textScale: scale);
      await show(tester, home, studentFacts);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Sign Out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
