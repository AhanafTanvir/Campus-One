import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

enum PillTone { neutral, info, success, warning, error, outline }

class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.tone = PillTone.neutral,
    this.wide = false,
    this.dot = false,
    this.strong = false,
  });

  final String label;
  final PillTone tone;
  final bool wide;
  final bool dot;

  /// Uses the bolder label style, as the grade pills do.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (tone) {
      PillTone.neutral => (c.surfaceContainer, c.onSecondaryContainer),
      PillTone.info => (c.primaryContainer, c.onPrimaryContainer),
      PillTone.success => (c.successContainer, c.onSuccessContainer),
      PillTone.warning => (c.warningContainer, c.onWarningContainer),
      PillTone.error => (c.errorContainer, c.onErrorContainer),
      PillTone.outline => (c.surface, c.onSurface),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: wide ? Space.md : Space.sm,
        vertical: Space.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.full),
        border: tone == PillTone.outline
            ? Border.all(color: c.outlineVariant)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: c.success,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: Space.xs),
          ],
          Flexible(
            child: Text(
              label,
              style: (strong ? AppText.labelMd : AppText.labelSm).copyWith(
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
