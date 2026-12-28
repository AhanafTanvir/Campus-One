import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

/// A section title with an optional widget on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: AppText.titleMd.copyWith(color: context.colors.onSurface),
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

/// A small text link, such as "See all", with a comfortable touch area.
class TextLink extends StatelessWidget {
  const TextLink(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm, horizontal: 2),
        child: Text(
          label,
          style: AppText.labelSm.copyWith(color: context.colors.primary),
        ),
      ),
    ),
  );
}

/// The large title at the top of a screen.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: Space.sm,
    runSpacing: Space.sm,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: AppText.headlineLg.copyWith(color: context.colors.onSurface),
        ),
      ),
      ?trailing,
    ],
  );
}

/// A mono code line above a title, with an optional line below.
class CodeTitle extends StatelessWidget {
  const CodeTitle({
    super.key,
    required this.code,
    required this.title,
    this.subtitle,
    this.large = false,
    this.muted = false,
  });

  final String code;
  final String title;
  final String? subtitle;
  final bool large;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          code,
          style: AppText.mono.copyWith(
            color: muted ? c.onSurfaceVariant : c.primary,
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          title,
          style: (large ? AppText.titleMd : AppText.titleSm).copyWith(
            color: muted ? c.onSurfaceVariant : c.onSurface,
          ),
        ),
        if (subtitle case final text?) ...[
          const SizedBox(height: Space.xs),
          Text(text, style: AppText.bodySm.copyWith(color: c.onSurfaceVariant)),
        ],
      ],
    );
  }
}

/// A 16 px icon followed by a short label, used for times and rooms.
class IconText extends StatelessWidget {
  const IconText(
    this.icon,
    this.text, {
    super.key,
    this.mono = false,
    this.color,
    this.iconColor,
  });

  final IconData icon;
  final String text;
  final bool mono;
  final Color? color;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: iconColor ?? c.onSurfaceVariant),
        const SizedBox(width: Space.xs),
        Flexible(
          child: Text(
            text,
            style: (mono ? AppText.mono : AppText.bodySm).copyWith(
              color: color ?? c.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// Two short items pushed apart, wrapping when they do not fit on one line.
class SpreadRow extends StatelessWidget {
  const SpreadRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Space.sm,
      runSpacing: Space.xs,
      children: children,
    ),
  );
}

/// A label and value on one line, for details screens.
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key, this.mono = false});

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: (mono ? AppText.mono : AppText.labelMd).copyWith(
                color: c.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The tinted 36 px square behind an icon.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: background ?? context.colors.secondaryContainer,
      borderRadius: BorderRadius.circular(Radii.md),
    ),
    child: Icon(icon, size: 20, color: foreground ?? context.colors.primary),
  );
}
