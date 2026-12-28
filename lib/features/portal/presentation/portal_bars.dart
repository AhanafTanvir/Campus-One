import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/glass_bar.dart';
import '../domain/portal_state.dart';

/// The header: logo or back arrow, and the connection status.
class PortalHeader extends StatelessWidget implements PreferredSizeWidget {
  const PortalHeader({super.key, required this.state, required this.onBack});

  final PortalState state;
  final VoidCallback onBack;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (dot, status) = switch (state) {
      PortalState(signingOut: true) => (c.warning, 'Signing out…'),
      PortalState(problem: PortalProblem.offline, loading: false) => (
        c.error,
        'Offline',
      ),
      PortalState(problem: PortalProblem.insecure, loading: false) => (
        c.error,
        'Not secure',
      ),
      PortalState(problem: != null, loading: false) => (
        c.error,
        'Portal unavailable',
      ),
      PortalState(loading: true) => (c.warning, 'Loading…'),
      PortalState(session: SessionStatus.signedIn) => (
        c.success,
        'Connected • Signed in',
      ),
      PortalState(session: SessionStatus.signedOut) => (
        c.success,
        'Connected • Not signed in',
      ),
      _ => (c.success, 'Connected'),
    };
    return GlassBar(
      top: true,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 60,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Row(
              children: [
                if (state.canGoBack && !state.atRoot) ...[
                  const SizedBox(width: Space.sm),
                  RoundIconButton(
                    icon: Symbols.arrow_back,
                    label: 'Back',
                    onPressed: onBack,
                  ),
                  const SizedBox(width: Space.sm),
                ] else
                  const SizedBox(width: Space.page),
                const AppLogo(size: 36),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AIUB One',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.titleMd.copyWith(color: c.primary),
                      ),
                      Row(
                        spacing: 6,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: dot,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.labelSm.copyWith(
                                color: c.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PortalBottomBar extends StatelessWidget {
  const PortalBottomBar({
    super.key,
    required this.onHome,
    required this.onMenu,
    required this.onSettings,
  });

  final VoidCallback onHome;
  final VoidCallback onMenu;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => GlassBar(
    child: SafeArea(
      top: false,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.xs,
          ),
          child: Row(
            children: [
              _Item(Symbols.home, 'Home', onHome),
              _Item(Symbols.menu, 'Menu', onMenu),
              _Item(Symbols.settings, 'Settings', onSettings),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = c.primary;
    return Expanded(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                Icon(icon, size: 22, color: color),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: AppText.labelSm.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
