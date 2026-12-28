import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.radius = Radii.lg,
    this.padding = const EdgeInsets.all(Space.lg),
    this.onTap,
    this.highlighted = false,
    this.muted = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Draws a strong primary border, used for the next class.
  final bool highlighted;

  /// Flattens the card, used for dropped courses.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: muted
            ? null
            : [
                BoxShadow(
                  color: c.shadow,
                  blurRadius: 24,
                  spreadRadius: -6,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: c.shadow,
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      child: Material(
        color: muted
            ? Color.alphaBlend(c.surface.withValues(alpha: 0.7), c.background)
            : c.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(
            color: highlighted ? c.primary : c.outlineVariant,
            width: highlighted ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// The thin rule used inside cards.
class CardDivider extends StatelessWidget {
  const CardDivider({super.key});

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    color: context.colors.outlineVariant.withValues(alpha: 0.6),
  );
}
