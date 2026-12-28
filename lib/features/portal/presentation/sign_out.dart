import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import 'portal_controller.dart';

/// Asks first, then signs out at the portal and on this phone.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final portal = ref.read(portalProvider.notifier);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text(
        'This signs you out of the AIUB portal and removes the session, '
        'cookies and downloaded files from this phone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: context.colors.onErrorContainer,
          ),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  if (!(confirmed ?? false)) return;
  router.go('/');
  final reached = await portal.signOut();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        reached
            ? 'You are signed out.'
            : 'Signed out on this phone. The portal could not be reached, '
                  'so its own session ends when it times out.',
      ),
    ),
  );
}
