import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'app_card.dart';
import 'buttons.dart';

/// An icon, a short explanation and an optional action.
class MessageCard extends StatelessWidget {
  const MessageCard({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      radius: Radii.xl,
      padding: const EdgeInsets.all(Space.xl),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(icon, size: 32, color: c.onSurfaceVariant),
            const SizedBox(height: Space.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.titleMd.copyWith(color: c.onSurface),
            ),
            if (message case final text?) ...[
              const SizedBox(height: Space.xs),
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
              ),
            ],
            if (action case final label?) ...[
              const SizedBox(height: Space.lg),
              AppButton(label: label, onPressed: onAction, outlined: true),
            ],
          ],
        ),
      ),
    );
  }
}
