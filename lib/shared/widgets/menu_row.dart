import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'text_blocks.dart';

/// A row in a settings-style list. It has either an action or a switch.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.danger = false,
  }) : value = null,
       onChanged = null;

  const MenuRow.toggle({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required bool this.value,
    required ValueChanged<bool> this.onChanged,
  }) : onTap = null,
       danger = false;

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;
  final bool? value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.md,
      ),
      child: Row(
        spacing: Space.md,
        children: [
          IconTile(
            icon: icon,
            background: danger ? c.errorContainer : null,
            foreground: danger ? c.onErrorContainer : null,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  title,
                  style: AppText.titleSm.copyWith(
                    color: danger ? c.onErrorContainer : c.onSurface,
                  ),
                ),
                if (subtitle case final text?)
                  Text(
                    text,
                    style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (value case final on?)
            Switch.adaptive(
              value: on,
              onChanged: onChanged,
              activeTrackColor: c.primary,
              activeThumbColor: c.onPrimary,
            )
          else if (onTap != null && !danger)
            Icon(Symbols.chevron_right, size: 20, color: c.onSurfaceVariant),
        ],
      ),
    );
    if (value case final on?) {
      return MergeSemantics(
        child: InkWell(onTap: () => onChanged!(!on), child: row),
      );
    }
    return Semantics(
      button: onTap != null,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
