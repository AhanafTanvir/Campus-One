import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'buttons.dart';
import 'glass_bar.dart';

/// Scrolling page content that passes beneath the glass bars.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.onRefresh});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final side = math.max(
      Space.page,
      (media.size.width - Space.maxContentWidth) / 2,
    );
    // A Column rather than a lazy list: pages are short, and cards keep their
    // animation state while scrolling.
    final scroll = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        side + media.padding.left,
        media.padding.top + Space.lg,
        side + media.padding.right,
        media.padding.bottom + Space.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.xl,
        children: children,
      ),
    );
    if (onRefresh == null) return scroll;
    return RefreshIndicator(
      onRefresh: onRefresh!,
      edgeOffset: media.padding.top,
      color: context.colors.primary,
      backgroundColor: context.colors.surface,
      child: scroll,
    );
  }
}

/// A page opened above the portal, with a glass header and a back button.
class DetailScaffold extends StatelessWidget {
  const DetailScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.onRefresh,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: GlassBar(
          top: true,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 60,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Row(
                  children: [
                    const SizedBox(width: Space.md),
                    RoundIconButton(
                      icon: Symbols.arrow_back,
                      label: 'Back',
                      onPressed: () =>
                          context.canPop() ? context.pop() : context.go('/'),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.titleMd.copyWith(color: c.primary),
                            ),
                          ),
                          if (subtitle case final text?)
                            Text(
                              text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.labelSm.copyWith(
                                color: c.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.lg),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: PageBody(onRefresh: onRefresh, children: children),
    );
  }
}
