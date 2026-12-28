import 'dart:async';

import 'package:aiub_one/features/portal/data/portal_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

const fakePortalPlus = '/* portal plus */';

/// A WebView without a browser. Tests play the part of the website.
class FakeWebViewPlatform extends WebViewPlatform
    with MockPlatformInterfaceMixin {
  final controllers = <FakeWebViewController>[];
  final cookies = FakeCookieManager();

  FakeWebViewController get web => controllers.last;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    final controller = FakeWebViewController(params);
    controllers.add(controller);
    return controller;
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => FakeNavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => FakeWebViewWidget(params);

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) => cookies;
}

class FakeWebViewController extends PlatformWebViewController
    with MockPlatformInterfaceMixin {
  FakeWebViewController(super.params) : super.implementation();

  late FakeNavigationDelegate delegate;
  final loads = <String>[];
  final scripts = <String>[];
  int reloads = 0;
  int backs = 0;
  bool hasBack = false;

  /// What the page answers to scripts that return something.
  Object Function(String script) answer = (_) => '{}';

  /// Whether the page on screen runs the Portal+ pages.
  bool portalPlus = false;

  /// Plays a page that loads normally and reports [facts].
  Future<void> show(String url, {String facts = '{}'}) async {
    portalPlus = false;
    answer = (script) => switch (script) {
      PortalPlus.isRunning => '$portalPlus',
      PortalPlus.isWanted => '${!portalPlus && url.contains('/Student')}',
      _ => script.contains('loginForm') ? facts : 'true',
    };
    delegate.started!(url);
    delegate.progress!(60);
    delegate.urlChange!(UrlChange(url: url));
    delegate.finished!(url);
    await pumpEventQueue();
  }

  Future<NavigationDecision> tap(String url, {bool main = true}) async =>
      await delegate.request!(NavigationRequest(url: url, isMainFrame: main));

  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      loads.add(params.uri.toString());
  @override
  Future<void> reload() async => reloads++;
  @override
  Future<bool> canGoBack() async => hasBack;
  @override
  Future<bool> canGoForward() async => false;
  @override
  Future<void> goBack() async => backs++;
  @override
  Future<void> runJavaScript(String javaScript) async {
    scripts.add(javaScript);
    if (javaScript == fakePortalPlus) portalPlus = true;
  }

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async =>
      answer(javaScript);
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async => delegate = handler as FakeNavigationDelegate;
  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> clearCache() async {}
  @override
  Future<void> clearLocalStorage() async {}
  @override
  Future<void> setOnJavaScriptAlertDialog(
    Future<void> Function(JavaScriptAlertDialogRequest request) callback,
  ) async {}
  @override
  Future<void> setOnJavaScriptConfirmDialog(
    Future<bool> Function(JavaScriptConfirmDialogRequest request) callback,
  ) async {}
  @override
  Future<void> setOnJavaScriptTextInputDialog(
    Future<String> Function(JavaScriptTextInputDialogRequest request) callback,
  ) async {}
  @override
  Future<void> setOnScrollPositionChange(
    void Function(ScrollPositionChange scrollPositionChange)? callback,
  ) async {}
}

class FakeNavigationDelegate extends PlatformNavigationDelegate
    with MockPlatformInterfaceMixin {
  FakeNavigationDelegate(super.params) : super.implementation();

  NavigationRequestCallback? request;
  PageEventCallback? started;
  PageEventCallback? finished;
  ProgressCallback? progress;
  WebResourceErrorCallback? error;
  UrlChangeCallback? urlChange;
  SslAuthErrorCallback? ssl;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback f) async =>
      request = f;
  @override
  Future<void> setOnPageStarted(PageEventCallback f) async => started = f;
  @override
  Future<void> setOnPageFinished(PageEventCallback f) async => finished = f;
  @override
  Future<void> setOnProgress(ProgressCallback f) async => progress = f;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback f) async =>
      error = f;
  @override
  Future<void> setOnUrlChange(UrlChangeCallback f) async => urlChange = f;
  @override
  Future<void> setOnSSlAuthError(SslAuthErrorCallback f) async => ssl = f;
}

class FakeWebViewWidget extends PlatformWebViewWidget
    with MockPlatformInterfaceMixin {
  FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand(key: Key('web'));
}

class FakeCookieManager extends PlatformWebViewCookieManager
    with MockPlatformInterfaceMixin {
  FakeCookieManager()
    : super.implementation(const PlatformWebViewCookieManagerCreationParams());

  final jar = <WebViewCookie>[];
  int cleared = 0;

  @override
  Future<bool> clearCookies() async {
    cleared++;
    jar.clear();
    return true;
  }

  @override
  Future<void> setCookie(WebViewCookie cookie) async => jar.add(cookie);
  @override
  Future<List<WebViewCookie>> getCookies(Uri url) async => [...jar];
}

class FakeSslError extends PlatformSslAuthError {
  FakeSslError() : super(certificate: null, description: 'bad');

  bool cancelled = false;
  bool proceeded = false;

  @override
  Future<void> cancel() async => cancelled = true;
  @override
  Future<void> proceed() async => proceeded = true;
}

Future<void> pumpEventQueue([int times = 20]) async {
  for (var i = 0; i < times; i++) {
    await Future<void>.value();
  }
}
