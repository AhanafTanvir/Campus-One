import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/app_lock/app_lock.dart';
import 'features/app_lock/lock_screen.dart';
import 'features/portal/presentation/portal_controller.dart';
import 'features/settings/presentation/settings_controller.dart';

class AiubOneApp extends ConsumerStatefulWidget {
  const AiubOneApp({super.key});

  @override
  ConsumerState<AiubOneApp> createState() => _AiubOneAppState();
}

class _AiubOneAppState extends ConsumerState<AiubOneApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final lock = ref.read(appLockProvider.notifier);
    final portal = ref.read(portalProvider.notifier);
    _lifecycle = AppLifecycleListener(
      onHide: () {
        lock.onHidden();
        unawaited(portal.onHidden());
      },
      onResume: () {
        lock.onResumed();
        portal.onResumed();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(appLockProvider);
    return MaterialApp.router(
      title: 'AIUB One',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(settingsProvider.select((s) => s.themeMode)),
      routerConfig: ref.watch(routerProvider),
      // The lock covers everything, dialogs included, while the portal keeps
      // its page underneath.
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          Offstage(offstage: locked, child: child),
          if (locked) const LockScreen(),
        ],
      ),
    );
  }
}
