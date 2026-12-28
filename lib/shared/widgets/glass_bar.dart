import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// The translucent, blurred surface behind the header and bottom bar.
class GlassBar extends StatelessWidget {
  const GlassBar({super.key, required this.child, this.top = false});

  final Widget child;

  /// True for a header, whose border is on its lower edge.
  final bool top;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final side = BorderSide(color: c.outlineVariant.withValues(alpha: 0.7));
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface.withValues(alpha: top ? 0.85 : 0.9),
            border: top ? Border(bottom: side) : Border(top: side),
          ),
          child: child,
        ),
      ),
    );
  }
}
