import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // In dark mode the plain surface is darker than the track around it.
    final selected = Theme.of(context).brightness == Brightness.dark
        ? c.primaryContainer
        : c.surface;
    return Container(
      padding: const EdgeInsets.all(Space.xs),
      decoration: BoxDecoration(
        color: c.surfaceContainer,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                inMutuallyExclusiveGroup: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: i == index ? null : () => onChanged(i),
                  child: AnimatedContainer(
                    duration: Motion.stateChange,
                    curve: Motion.stateCurve,
                    constraints: const BoxConstraints(minHeight: 36),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      vertical: Space.sm,
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      color: i == index
                          ? selected
                          : selected.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(Radii.sm),
                      boxShadow: i == index
                          ? [
                              BoxShadow(
                                color: c.shadow,
                                blurRadius: 3,
                                offset: const Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: AppText.labelSm.copyWith(
                          color: i == index ? c.primary : c.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A scrolling row of filters where one is always selected.
class FilterPills extends StatelessWidget {
  const FilterPills({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: Space.sm,
        children: [
          for (final (i, label) in labels.indexed)
            Semantics(
              button: true,
              selected: i == index,
              child: Material(
                color: i == index ? c.primary : c.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: i == index ? c.primary : c.outlineVariant,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Text(
                      label,
                      style: AppText.labelSm.copyWith(
                        color: i == index ? c.onPrimary : c.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
