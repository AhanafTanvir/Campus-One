import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/buttons.dart';
import '../portal/presentation/portal_controller.dart';
import 'app_lock.dart';
import 'auth_background.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    final ok = await ref.read(appLockProvider.notifier).unlock();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !ok;
    });
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    final lock = ref.read(appLockProvider.notifier);
    // The lock stays until the session is gone.
    await ref.read(portalProvider.notifier).signOut();
    await lock.remove();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AuthBackground(
      children: [
        const AuthHeader(),
        AppCard(
          radius: Radii.xl,
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Symbols.fingerprint, size: 56, color: c.primary),
              const SizedBox(height: Space.lg),
              Text(
                'AIUB One is locked',
                textAlign: TextAlign.center,
                style: AppText.headlineMd.copyWith(color: c.onSurface),
              ),
              const SizedBox(height: Space.xs),
              Text(
                _failed
                    ? 'That did not work. Try again, or sign out and use your '
                          'portal password.'
                    : 'Unlock to continue.',
                textAlign: TextAlign.center,
                style: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: Space.xl),
              AppButton(label: 'Unlock', loading: _busy, onPressed: _unlock),
              const SizedBox(height: Space.md),
              AppButton(
                label: 'Sign out instead',
                outlined: true,
                onPressed: _busy ? null : _signOut,
              ),
            ],
          ),
        ),
        const AuthFooter(),
      ],
    );
  }
}
