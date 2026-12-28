import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/portal/presentation/portal_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../shared/widgets/not_found_screen.dart';

/// Settings opens above the portal, so the WebView keeps its page.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    errorBuilder: (_, _) => const NotFoundScreen(),
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const PortalScreen(),
        routes: [
          GoRoute(path: 'settings', builder: (_, _) => const SettingsScreen()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
