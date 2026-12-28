import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/links.dart';
import '../../../shared/widgets/menu_row.dart';
import '../../app_lock/app_lock.dart';
import '../../settings/presentation/settings_controller.dart';
import '../data/portal_theme.dart';
import '../domain/portal_look.dart';
import 'portal_bars.dart';
import 'portal_controller.dart';
import 'portal_loader.dart';
import 'portal_menu.dart';
import 'portal_problem_view.dart';
import 'portal_splash.dart';
import 'pull_to_refresh.dart';
import 'sign_out.dart';

/// The real AIUB portal, with the AIUB One controls around it.
class PortalScreen extends ConsumerStatefulWidget {
  const PortalScreen({super.key});

  @override
  ConsumerState<PortalScreen> createState() => _PortalScreenState();
}

class _PortalScreenState extends ConsumerState<PortalScreen>
    implements PortalUi {
  late final PortalController _portal;

  /// The splash never holds back a slow portal for long.
  static const _splashAtMost = Duration(seconds: 6);
  bool _splashOver = false;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _portal = ref.read(portalProvider.notifier)..ui = this;
    _splashTimer = Timer(
      _splashAtMost,
      () => setState(() => _splashOver = true),
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _portal.start(keepSession: ref.read(settingsProvider).keepSession),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyLook(ref.read(settingsProvider).portalLook);
  }

  Color _pageColor(PortalLook look) =>
      PortalTheme.colors(
        look,
        dark: Theme.of(context).brightness == Brightness.dark,
      )?.background ??
      Colors.white;

  void _applyLook(PortalLook look) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    unawaited(_portal.setLook(look, dark: dark, background: _pageColor(look)));
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    if (_portal.ui == this) _portal.ui = null;
    super.dispose();
  }

  Future<void> _openMenu() async {
    final unread = await _portal.unreadNotifications();
    if (!mounted) return;
    final choice = await showModalBottomSheet<MenuChoice>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          PortalMenuSheet(state: ref.read(portalProvider), unread: unread),
    );
    if (!mounted) return;
    switch (choice) {
      case OpenLink(:final uri):
        await _portal.open(uri);
      case OpenNotifications():
        await _portal.openNotifications();
      case OpenNotices():
        await openLink(context, AppConfig.noticesUrl);
      case SignOut():
        await confirmSignOut(context, ref);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      settingsProvider.select((s) => s.portalLook),
      (_, look) => _applyLook(look),
    );
    final state = ref.watch(portalProvider);
    final locked = ref.watch(appLockProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final page = _pageColor(
      ref.watch(settingsProvider.select((s) => s.portalLook)),
    );
    final splash = !state.opened && !_splashOver;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark || splash
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: !state.canGoBack && !locked,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !locked) unawaited(_portal.back());
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Scaffold(
              // The WebView sits between the bars, never beneath them.
              appBar: PortalHeader(state: state, onBack: _portal.back),
              bottomNavigationBar: PortalBottomBar(
                onHome: _portal.home,
                onMenu: _openMenu,
                onSettings: () => context.go('/settings'),
              ),
              body: Column(
                children: [
                  if (state.sessionEnded)
                    _SessionEnded(onClose: _portal.dismissSessionEnded),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: page),
                        if (state.web case final web?)
                          PullToRefresh(
                            canPull: (at) => _portal.canPullAt(at.dx, at.dy),
                            onRefresh: _portal.reload,
                            child: WebViewWidget(
                              key: ObjectKey(web),
                              controller: web,
                            ),
                          ),
                        if (state.problem case final problem?)
                          PortalProblemView(
                            problem: problem,
                            onRetry: _portal.reload,
                          ),
                        LoadingCover(active: state.loading, background: page),
                        // Nothing personal stays visible while signing out.
                        if (state.signingOut)
                          LoadingCover(
                            active: true,
                            limited: false,
                            background: page,
                            label: 'Signing out',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            IgnorePointer(
              ignoring: !splash,
              child: AnimatedSwitcher(
                duration: Duration.zero,
                reverseDuration: Motion.surfaceEnter,
                child: splash ? const PortalSplash() : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- PortalUi

  Future<T?> _dialog<T>({
    required String title,
    required Widget content,
    required List<Widget> Function(BuildContext) actions,
  }) async => mounted
      ? showDialog<T>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(child: content),
            actions: actions(context),
          ),
        )
      : null;

  static const _portalSays = 'The portal says';

  @override
  Future<void> alert(String message) => _dialog<void>(
    title: _portalSays,
    content: Text(message),
    actions: (context) => [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('OK'),
      ),
    ],
  );

  List<Widget> _choice(
    BuildContext context, {
    String yes = 'OK',
    Object? Function()? value,
  }) => [
    TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Cancel'),
    ),
    TextButton(
      onPressed: () => Navigator.pop(context, value == null ? true : value()),
      child: Text(yes),
    ),
  ];

  @override
  Future<bool> confirm(String message) async =>
      await _dialog<Object>(
        title: _portalSays,
        content: Text(message),
        actions: (context) => _choice(context),
      ) ==
      true;

  @override
  Future<String?> prompt(String message, String? initial) async {
    var text = initial ?? '';
    final answer = await _dialog<Object>(
      title: _portalSays,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          TextFormField(
            initialValue: initial,
            autofocus: true,
            onChanged: (value) => text = value,
          ),
        ],
      ),
      actions: (context) => _choice(context, value: () => text),
    );
    return answer as String?;
  }

  @override
  Future<void> openOutside(Uri uri) async {
    final web = uri.scheme.startsWith('http');
    final leave = await _dialog<Object>(
      title: 'Leave AIUB One?',
      content: Text(
        web
            ? 'This link goes to ${uri.host}. It opens in your browser.'
            : 'This opens ${uri.path} in another app.',
      ),
      actions: (context) => _choice(context, yes: 'Open'),
    );
    if (leave == true && mounted) await openLink(context, uri.toString());
  }

  @override
  Future<List<String>> chooseFiles({
    required bool many,
    required List<String> types,
  }) async {
    final wanted = [
      for (final t in types.expand((t) => t.split(',')))
        if (t.trim().isNotEmpty) t.trim(),
    ];
    final groups = [
      if (wanted.isNotEmpty && !wanted.contains('*/*'))
        XTypeGroup(
          mimeTypes: [
            for (final t in wanted)
              if (t.contains('/')) t,
          ],
          extensions: [
            for (final t in wanted)
              if (t.startsWith('.')) t.substring(1),
          ],
        ),
    ];
    try {
      final files = many
          ? await openFiles(acceptedTypeGroups: groups)
          : [?await openFile(acceptedTypeGroups: groups)];
      return [for (final f in files) Uri.file(f.path).toString()];
    } on Object {
      notify('Could not choose a file.');
      return const [];
    }
  }

  @override
  void notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Future<void> fileReady(File file) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final c = context.colors;
    final name = file.uri.pathSegments.last;
    final open = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xl),
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.titleMd.copyWith(color: c.onSurface),
              ),
            ),
            const SizedBox(height: Space.sm),
            MenuRow(
              icon: Symbols.file_open,
              title: 'Open',
              onTap: () => Navigator.pop(context, true),
            ),
            MenuRow(
              icon: Symbols.ios_share,
              title: 'Save or Share',
              subtitle:
                  'Keep a copy. AIUB One removes its own when it restarts',
              onTap: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: Space.sm),
          ],
        ),
      ),
    );
    if (open == null) return;
    try {
      if (open) {
        final result = await OpenFilex.open(file.path);
        if (result.type == ResultType.noAppToOpen) {
          notify('No app on this phone can open this file.');
        } else if (result.type != ResultType.done) {
          notify('Could not open this file.');
        }
      } else {
        final box = mounted ? context.findRenderObject() as RenderBox? : null;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path)],
            // iPads need to know where the sheet points to.
            sharePositionOrigin: box == null
                ? null
                : Rect.fromCenter(
                    center: box.size.center(Offset.zero),
                    width: 1,
                    height: 1,
                  ),
          ),
        );
      }
    } on Object {
      notify('Could not open this file.');
    }
  }
}

class _SessionEnded extends StatelessWidget {
  const _SessionEnded({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: ColoredBox(
        color: c.warningContainer,
        child: Row(
          children: [
            const SizedBox(width: Space.page),
            Expanded(
              child: Text(
                'The portal ended your session. Sign in again to continue.',
                style: AppText.bodyMd.copyWith(color: c.onWarningContainer),
              ),
            ),
            IconButton(
              onPressed: onClose,
              icon: Icon(
                Symbols.close,
                size: 20,
                color: c.onWarningContainer,
                semanticLabel: 'Close',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
