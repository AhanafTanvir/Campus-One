import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/portal_state.dart';

/// What the student chose in the menu.
sealed class MenuChoice {
  const MenuChoice();
}

class OpenLink extends MenuChoice {
  const OpenLink(this.uri);

  final Uri uri;
}

class OpenNotifications extends MenuChoice {
  const OpenNotifications();
}

class OpenNotices extends MenuChoice {
  const OpenNotices();
}

class SignOut extends MenuChoice {
  const SignOut();
}

/// Everything the portal's own menus and top bar offer, under the portal's own
/// headings.
class PortalMenuSheet extends StatelessWidget {
  const PortalMenuSheet({super.key, required this.state, this.unread = 0});

  final PortalState state;
  final int unread;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final signedIn = state.session == SessionStatus.signedIn;
    final groups = <String, List<PortalLink>>{};
    for (final link in state.links) {
      (groups[link.group] ??= []).add(link);
    }
    // Links outside the headings are about the student: profile, password.
    final account = groups.remove('') ?? const <PortalLink>[];

    Widget link(PortalLink link, [IconData? icon]) => _MenuItem(
      title: link.title,
      icon: icon,
      onTap: () => Navigator.pop(context, OpenLink(link.uri)),
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.xl,
                0,
                Space.xl,
                Space.sm,
              ),
              child: Text(
                'Menu',
                style: AppText.headlineMd.copyWith(color: c.onSurface),
              ),
            ),
            if (!signedIn)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xl,
                  0,
                  Space.xl,
                  Space.xl,
                ),
                child: Text(
                  'Sign in to the portal first. Its menu then appears here.',
                  style: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
                ),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.notifications)
                        _MenuItem(
                          title: 'Notifications',
                          icon: Symbols.notifications,
                          badge: unread,
                          onTap: () =>
                              Navigator.pop(context, const OpenNotifications()),
                        ),
                      _MenuItem(
                        title: 'AIUB Notices',
                        icon: Symbols.campaign,
                        onTap: () =>
                            Navigator.pop(context, const OpenNotices()),
                      ),
                      if (state.links.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.xl,
                            vertical: Space.md,
                          ),
                          child: Text(
                            'This page has no menu links that AIUB One can '
                            'list. Use the menu on the page itself.',
                            style: AppText.bodyMd.copyWith(
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ),
                      for (final MapEntry(:key, :value) in groups.entries) ...[
                        _Heading(key),
                        for (final item in value) link(item),
                      ],
                      const _Heading('Account'),
                      for (final item in account)
                        link(item, switch (item.uri.path.toLowerCase()) {
                          '/student/home/profile' => Symbols.person,
                          '/student/credential/changepassword' => Symbols.key,
                          _ => null,
                        }),
                      _MenuItem(
                        title: 'Sign Out',
                        icon: Symbols.logout,
                        danger: true,
                        onTap: () => Navigator.pop(context, const SignOut()),
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.xl,
        Space.lg,
        Space.xl,
        Space.xs,
      ),
      child: Text(
        text,
        style: AppText.labelSm.copyWith(color: context.colors.primary),
      ),
    ),
  );
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.title,
    required this.onTap,
    this.icon,
    this.badge = 0,
    this.danger = false,
  });

  final String title;
  final VoidCallback onTap;
  final IconData? icon;
  final int badge;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = danger ? c.onErrorContainer : c.onSurface;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.xl,
            vertical: Space.sm,
          ),
          child: Row(
            spacing: Space.md,
            children: [
              if (icon case final icon?)
                Icon(icon, size: 22, color: danger ? color : c.primary),
              Expanded(
                child: Text(
                  title,
                  style: AppText.titleSm.copyWith(color: color),
                ),
              ),
              if (badge > 0)
                Badge(
                  label: Text(badge > 99 ? '99+' : '$badge'),
                  backgroundColor: c.primary,
                  textColor: c.onPrimary,
                ),
              if (!danger)
                Icon(
                  Symbols.chevron_right,
                  size: 20,
                  color: c.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
