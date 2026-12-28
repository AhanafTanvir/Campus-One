import 'dart:async';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../data/page_reader.dart';
import '../data/portal_bars_script.dart';
import '../data/portal_files.dart';
import '../data/portal_plus.dart';
import '../data/portal_theme.dart';
import '../data/session_keeper.dart';
import '../domain/navigation_policy.dart';
import '../domain/portal_look.dart';
import '../domain/portal_state.dart';

/// What the controller needs a person to see or decide.
abstract interface class PortalUi {
  Future<void> alert(String message);
  Future<bool> confirm(String message);
  Future<String?> prompt(String message, String? initial);

  /// Asks before leaving the app, then opens the address.
  Future<void> openOutside(Uri uri);
  Future<List<String>> chooseFiles({
    required bool many,
    required List<String> types,
  });
  void notify(String message);
  void fileReady(File file);
}

/// Whether the portal can be reached. Replaced in tests.
typedef Reachable = Future<bool> Function();

final reachableProvider = Provider<Reachable>(
  (ref) => () async {
    try {
      final found = await InternetAddress.lookup(AppConfig.portalHost)
          .timeout(const Duration(seconds: 5));
      return found.isNotEmpty;
    } on Object {
      return false;
    }
  },
);

final portalProvider = NotifierProvider<PortalController, PortalState>(
  PortalController.new,
);

/// Drives the WebView that shows the real portal.
class PortalController extends Notifier<PortalState> {
  PortalUi? ui;

  WebViewController? _web;
  bool _started = false;

  /// How long a page may take to answer one of the app's small scripts.
  static const _scriptTimeout = Duration(seconds: 5);

  /// Shorter, because the menu waits for it before it opens.
  static const _unreadTimeout = Duration(milliseconds: 500);
  static const _signOutTimeout = Duration(seconds: 12);
  static const _recoverEvery = Duration(seconds: 8);

  PortalLook _look = PortalLook.original;
  bool _dark = false;
  Color _background = AppColors.light.background;
  bool _keepSession = true;

  /// The address asked for last, until the page behind it appears.
  String? _pending;
  Uri _current = AppConfig.portalHome;
  double _scrollY = 0;
  bool _leaving = false;

  /// The app's Menu holds the links of the page on screen.
  bool _menuRead = false;
  Timer? _recovery;
  Completer<void>? _signedOut;

  SessionKeeper get _keeper => ref.read(sessionKeeperProvider);
  PortalFiles get _files => ref.read(portalFilesProvider);

  @override
  PortalState build() {
    ref.onDispose(() => _recovery?.cancel());
    return const PortalState();
  }

  Future<void> start({required bool keepSession}) async {
    if (_started) return;
    _started = true;
    _keepSession = keepSession;
    _web = await _create();
    unawaited(_files.clear());
    if (_keepSession) {
      await _keeper.restore();
    } else {
      await _keeper.clear();
    }
    if (!ref.mounted) return;
    state = state.copyWith(web: _web);
    await _load(AppConfig.portalHome);
  }

  // ---------------------------------------------------------------- setup

  Future<WebViewController> _create() async {
    final web = WebViewController();
    await web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await web.setBackgroundColor(_background);
    await web.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: _onNavigation,
        onPageStarted: (url) => _onStarted(web, url),
        onPageFinished: (url) => _onFinished(web, url),
        onProgress: (value) => _onProgress(web, value),
        onUrlChange: (change) => _onUrlChange(web, change.url),
        onWebResourceError: (error) => _onError(web, error),
        // An invalid certificate is always refused. There is no way past it.
        onSslAuthError: (error) {
          unawaited(error.cancel());
          _fail(PortalProblem.insecure);
        },
      ),
    );
    await web.setOnJavaScriptAlertDialog(
      (request) async => ui?.alert(request.message),
    );
    await web.setOnJavaScriptConfirmDialog(
      (request) async => await ui?.confirm(request.message) ?? false,
    );
    await web.setOnJavaScriptTextInputDialog(
      (request) async =>
          await ui?.prompt(request.message, request.defaultText) ?? '',
    );
    await web.setOnScrollPositionChange((at) => _scrollY = at.y);

    switch (web.platform) {
      case final AndroidWebViewController android:
        await android.setAllowFileAccess(false);
        await android.setAllowContentAccess(false);
        await android.setGeolocationEnabled(false);
        await android.setMixedContentMode(MixedContentMode.neverAllow);
        await android.setOverScrollMode(WebViewOverScrollMode.never);
        await android.setOnShowFileSelector(
          (request) async =>
              await ui?.chooseFiles(
                many: request.mode == FileSelectorMode.openMultiple,
                types: request.acceptTypes,
              ) ??
              const [],
        );
      case final WebKitWebViewController ios:
        await ios.setAllowsBackForwardNavigationGestures(true);
    }
    return web;
  }

  // ----------------------------------------------------------- navigation

  Future<NavigationDecision> _onNavigation(NavigationRequest request) async {
    final action = NavigationPolicy.decide(
      request.url,
      isMainFrame: request.isMainFrame,
    );
    if (!request.isMainFrame) {
      return action is OpenInside
          ? NavigationDecision.navigate
          : NavigationDecision.prevent;
    }
    switch (action) {
      case OpenInside():
        // Android reports a download by asking for the same address again
        // before any page has appeared.
        if (defaultTargetPlatform == TargetPlatform.android &&
            request.url == _pending) {
          _pending = null;
          unawaited(_download(Uri.parse(request.url)));
          return NavigationDecision.prevent;
        }
        if (_logout.hasMatch(Uri.parse(request.url).path)) _askedToLeave = true;
        _pending = request.url;
        // Shows at once that the tap worked, before the portal answers.
        if (!_isSamePage(request.url)) {
          state = state.copyWith(loading: true, progress: 0);
        }
        return NavigationDecision.navigate;
      case OpenSecurely(:final uri):
        unawaited(_load(uri));
      case OpenOutside(:final uri):
        unawaited(ui?.openOutside(uri));
      case SaveFile(:final uri):
        unawaited(_download(uri));
      case Refuse():
        ui?.notify('That link cannot be opened here.');
    }
    return NavigationDecision.prevent;
  }

  /// Whether an address only jumps to another part of the page on screen.
  bool _isSamePage(String url) {
    final uri = Uri.parse(url);
    return uri.hasFragment && uri.removeFragment() == _current.removeFragment();
  }

  static final _root = RegExp(r'^/(student|login)?/?$', caseSensitive: false);

  Future<void> _load(Uri uri) async {
    _pending = uri.toString();
    _current = uri;
    state = state.copyWith(loading: true, progress: 0);
    await _web?.loadRequest(uri);
  }

  Future<void> open(Uri uri) async {
    if (NavigationPolicy.isPortal(uri)) await _load(uri);
  }

  Future<void> home() => _load(AppConfig.portalHome);

  Future<void> back() async {
    if (await _web?.canGoBack() ?? false) await _web?.goBack();
  }

  Future<void> reload() async {
    if (state.problem != null) return _load(_current);
    state = state.copyWith(loading: true, progress: 0);
    await _web?.reload();
  }

  // ----------------------------------------------------------------- page

  void _onStarted(WebViewController web, String url) {
    if (web != _web) return;
    final uri = Uri.tryParse(url);
    if (uri == null || url == 'about:blank') return;
    // A form can post to another site without asking first, so check again.
    if (!NavigationPolicy.isTrusted(uri)) {
      _leaving = true;
      ui?.notify('AIUB One only opens the AIUB portal.');
      unawaited(_load(AppConfig.portalHome));
      return;
    }
    _leaving = false;
    _menuRead = false;
    _current = uri;
    _scrollY = 0;
    _recovery?.cancel();
    state = state.copyWith(loading: true, problem: () => null);
    unawaited(_applyLook());
  }

  void _onProgress(WebViewController web, int value) {
    if (web != _web) return;
    state = state.copyWith(progress: value);
    if (value < 30 || value >= 100) return;
    unawaited(_applyLook());
    unawaited(_addPortalPlus());
  }

  void _onUrlChange(WebViewController web, String? url) {
    if (web != _web) return;
    if (defaultTargetPlatform == TargetPlatform.android) _pending = null;
    unawaited(_updateHistory());
  }

  Future<void> _onFinished(WebViewController web, String url) async {
    if (web != _web || _leaving) return;
    // Android also reports a failed page as finished.
    if (state.problem != null) return;
    await _applyLook();
    unawaited(_addPortalPlus());
    PageFacts facts;
    try {
      facts = PageReader.parse(
        await web.runJavaScriptReturningResult(PageReader.script),
      );
    } on Object {
      facts = const PageFacts(session: SessionStatus.unknown, links: []);
    }
    if (!ref.mounted || web != _web || state.problem != null) return;
    if (facts.browserError) return _fail(PortalProblem.offline);
    _menuRead =
        facts.session == SessionStatus.signedIn && facts.links.isNotEmpty;
    await _applyBars();
    if (!ref.mounted || web != _web) return;
    await _onFacts(facts, Uri.tryParse(url));
    await _updateHistory();
  }

  Future<void> _onFacts(PageFacts facts, Uri? uri) async {
    final before = state.session;
    // A page that says nothing about the session does not change it.
    final session = facts.session == SessionStatus.unknown
        ? before
        : facts.session;
    final ended =
        before == SessionStatus.signedIn &&
        session == SessionStatus.signedOut &&
        !_askedToLeave;
    state = state.copyWith(
      loading: false,
      opened: true,
      progress: 100,
      atRoot: _root.hasMatch(_current.path),
      session: session,
      sessionEnded: switch (session) {
        SessionStatus.signedOut => ended || state.sessionEnded,
        _ => false,
      },
      links: session == SessionStatus.signedOut
          ? const []
          : facts.links.isEmpty
          ? state.links
          : facts.links,
      notifications: facts.notifications,
    );
    switch (facts.session) {
      case SessionStatus.signedIn:
        _askedToLeave = false;
        if (_keepSession) await _keeper.save();
      case SessionStatus.signedOut:
        _askedToLeave = false;
        await _keeper.clear();
        if (_signedOut case final waiting? when !waiting.isCompleted) {
          waiting.complete();
        }
      case SessionStatus.unknown:
        break;
    }
  }

  static final _logout = RegExp('log-?(out|off)', caseSensitive: false);

  /// True after the student used a logout link, theirs or the portal's.
  bool _askedToLeave = false;

  void dismissSessionEnded() => state = state.copyWith(sessionEnded: false);

  Future<void> _updateHistory() async {
    final web = _web;
    if (web == null) return;
    final back = await web.canGoBack();
    if (!ref.mounted || web != _web) return;
    state = state.copyWith(canGoBack: back);
  }

  // --------------------------------------------------------------- errors

  static const _offline = {
    // Android
    WebResourceErrorType.hostLookup,
    WebResourceErrorType.connect,
    WebResourceErrorType.io,
  };

  void _onError(WebViewController web, WebResourceError error) {
    if (web != _web || error.isForMainFrame == false) return;
    if (error.errorType == WebResourceErrorType.webContentProcessTerminated) {
      _fail(PortalProblem.failed);
      return;
    }
    final apple = web.platform is WebKitWebViewController;
    // Cancelled, usually because another page was opened.
    if (apple && error.errorCode == -999) return;
    // iOS stops a page that turns out to be a file.
    if (apple && error.errorCode == 102) {
      final file = Uri.tryParse(_pending ?? '');
      _pending = null;
      state = state.copyWith(loading: false);
      if (file != null && file.hasScheme) unawaited(_download(file));
      return;
    }
    if (state.problem == PortalProblem.insecure) return;
    _fail(switch (error) {
      WebResourceError(:final errorType?) when _offline.contains(errorType) =>
        PortalProblem.offline,
      WebResourceError(errorType: WebResourceErrorType.timeout) =>
        PortalProblem.timeout,
      WebResourceError(errorType: WebResourceErrorType.failedSslHandshake) =>
        PortalProblem.insecure,
      WebResourceError(:final errorCode) when apple => switch (errorCode) {
        -1001 => PortalProblem.timeout,
        -1003 ||
        -1004 ||
        -1005 ||
        -1006 ||
        -1009 ||
        -1020 => PortalProblem.offline,
        <= -1200 && >= -1206 || -1022 => PortalProblem.insecure,
        _ => PortalProblem.failed,
      },
      _ => PortalProblem.failed,
    });
  }

  void _fail(PortalProblem problem) {
    _pending = null;
    state = state.copyWith(
      loading: false,
      opened: true,
      problem: () => problem,
    );
    _recovery?.cancel();
    if (problem != PortalProblem.offline) return;
    // Comes back by itself once the connection does.
    _recovery = Timer.periodic(_recoverEvery, (_) => _recover());
  }

  Future<void> _recover() async {
    if (state.problem != PortalProblem.offline || state.loading) return;
    if (!await ref.read(reachableProvider)()) return;
    if (ref.mounted && state.problem == PortalProblem.offline) await reload();
  }

  // ----------------------------------------------------------------- look

  Future<void> setLook(
    PortalLook look, {
    required bool dark,
    required Color background,
  }) async {
    if (look == _look && dark == _dark && background == _background) return;
    final rebuilt =
        _look == PortalLook.portalPlus && look != PortalLook.portalPlus;
    _look = look;
    _dark = dark;
    _background = background;
    await _web?.setBackgroundColor(background);
    // Rebuilt pages only turn back into the portal's own by loading again.
    if (rebuilt && !state.loading && await _hasPortalPlus()) return reload();
    await _applyLook();
    await _applyBars();
    if (!state.loading) await _addPortalPlus();
  }

  /// Hides the portal's own menu rows where the app's Menu takes their place.
  /// The Original look keeps them.
  Future<void> _applyBars() async {
    try {
      await _web?.runJavaScript(
        PortalBars.script(hide: _menuRead && _look != PortalLook.original),
      );
    } on Object {
      // The rows stay, and so does everything in them.
    }
  }

  /// How many new notifications the portal counts on this page.
  Future<int> unreadNotifications() async {
    if (!state.notifications) return 0;
    try {
      final result = await _web
          ?.runJavaScriptReturningResult(PortalBars.unread)
          .timeout(_unreadTimeout);
      return num.tryParse('$result')?.toInt() ?? 0;
    } on Object {
      return 0;
    }
  }

  Future<void> openNotifications() async {
    var shown = false;
    try {
      final result = await _web?.runJavaScriptReturningResult(
        PortalBars.openNotifications(_background),
      );
      shown = PortalPlus.isTrue(result);
    } on Object {
      // Reported below.
    }
    if (!shown) {
      ui?.notify('Notifications could not be opened. Try Home first.');
    }
  }

  Future<void> _applyLook() async {
    try {
      await _web?.runJavaScript(PortalTheme.script(_look, dark: _dark));
    } on Object {
      // The original look is always fine.
    }
  }

  Future<bool> _hasPortalPlus() async {
    try {
      final result = await _web?.runJavaScriptReturningResult(
        PortalPlus.isRunning,
      );
      return PortalPlus.isTrue(result);
    } on Object {
      return false;
    }
  }

  Future<void> _addingPlus = Future.value();

  /// Runs the Portal+ pages once on each student page. Page events can come
  /// together, so each one waits for the last.
  Future<void> _addPortalPlus() =>
      _addingPlus = _addingPlus.then((_) => _runPortalPlus());

  Future<void> _runPortalPlus() async {
    final web = _web;
    if (web == null || _look != PortalLook.portalPlus) return;
    try {
      final wanted = await web
          .runJavaScriptReturningResult(PortalPlus.isWanted)
          .timeout(_scriptTimeout);
      if (!PortalPlus.isTrue(wanted)) return;
      await web.runJavaScript(await ref.read(portalPlusProvider.future));
    } on Object {
      // The portal's own page stays, with the app's style on it.
    }
  }

  // --------------------------------------------------------------- gestures

  /// Whether a downward pull at this point should refresh the page, rather
  /// than scroll something inside it.
  Future<bool> canPullAt(double x, double y) async {
    if (_scrollY > 0 || state.loading) return false;
    if (state.problem != null) return true;
    try {
      final result = await _web?.runJavaScriptReturningResult('''
(function (x, y) {
  var v = window.visualViewport, s = v ? v.scale : 1;
  if (s > 1.05 || window.scrollY > 0) return false;
  if (document.body && document.body.classList.contains('modal-open')) return false;
  if (document.getElementById('aiub-one-shade')) return false;
  var e = document.elementFromPoint(x, y);
  if (e && /^(INPUT|TEXTAREA|SELECT|CANVAS|IFRAME)\$/.test(e.tagName)) return false;
  for (; e && e !== document.body && e !== document.documentElement; e = e.parentElement) {
    if (e.scrollTop > 0) return false;
  }
  return true;
})($x, $y)''');
      return '$result' == 'true' || '$result' == '1';
    } on Object {
      return false;
    }
  }

  // ---------------------------------------------------------------- files

  Future<void> _download(Uri uri) async {
    final web = _web;
    if (web == null) return;
    state = state.copyWith(loading: false);
    final notice = Timer(
      const Duration(milliseconds: 700),
      () => ui?.notify('Downloading…'),
    );
    final result = await _files.download(uri, web.runJavaScriptReturningResult);
    notice.cancel();
    if (!ref.mounted || web != _web) return;
    switch (result) {
      case Downloaded(:final file):
        ui?.fileReady(file);
      case NotAFile():
        await _load(uri);
      case DownloadFailed(:final message):
        ui?.notify(message);
    }
  }

  // -------------------------------------------------------------- session

  Future<void> setKeepSession(bool keep) async {
    _keepSession = keep;
    if (!keep) return _keeper.clear();
    if (state.session == SessionStatus.signedIn) await _keeper.save();
  }

  /// Copies the newest session before iOS can close the app.
  Future<void> onHidden() async {
    if (_keepSession && state.session == SessionStatus.signedIn) {
      await _keeper.save();
    }
  }

  void onResumed() => unawaited(_recover());

  /// Signs out on the portal's own logout page, then removes every trace of
  /// the session from this phone.
  ///
  /// Returns false when the portal could not be reached, so that only this
  /// phone was signed out.
  Future<bool> signOut() async {
    if (state.signingOut) return false;
    state = state.copyWith(signingOut: true);
    _askedToLeave = true;
    final waiting = _signedOut = Completer<void>();
    var confirmed = true;
    try {
      await _load(AppConfig.portalLogout);
      await waiting.future.timeout(_signOutTimeout);
    } on Object {
      confirmed = false;
    }
    _signedOut = null;

    await _keeper.clear();
    await _files.clear();
    try {
      await WebViewCookieManager().clearCookies();
      await _web?.clearLocalStorage();
      await _web?.clearCache();
    } on Object {
      confirmed = false;
    }
    if (!ref.mounted) return confirmed;
    // A new WebView, so Back cannot return to the last student's pages.
    _recovery?.cancel();
    _askedToLeave = false;
    _web = await _create();
    state = PortalState(
      web: _web,
      opened: true,
      session: SessionStatus.signedOut,
    );
    await _load(AppConfig.portalHome);
    return confirmed;
  }
}
