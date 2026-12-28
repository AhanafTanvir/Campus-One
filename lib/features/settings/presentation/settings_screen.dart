import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/links.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/menu_row.dart';
import '../../../shared/widgets/page_scaffolds.dart';
import '../../../shared/widgets/segmented_tabs.dart';
import '../../../shared/widgets/text_blocks.dart';
import '../../app_lock/biometric_service.dart';
import '../../portal/domain/portal_look.dart';
import '../../portal/domain/portal_state.dart';
import '../../portal/presentation/portal_controller.dart';
import '../../portal/presentation/sign_out.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _modes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];

  Future<void> _setBiometric(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final settings = ref.read(settingsProvider.notifier);
    final service = ref.read(biometricServiceProvider);
    if (on && !await service.isAvailable()) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Add a fingerprint or face in your phone settings first.',
          ),
        ),
      );
      return;
    }
    // Asked both ways, so nobody else can switch the lock off.
    final ok = await service.authenticate(
      on ? 'Turn on biometric unlock' : 'Turn off biometric unlock',
    );
    if (ok) await settings.setBiometricLock(on);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final signedOut =
        ref.watch(portalProvider.select((s) => s.session)) ==
        SessionStatus.signedOut;
    return DetailScaffold(
      title: 'Settings',
      children: [
        Column(
          spacing: Space.md,
          children: [
            const SectionHeader('Appearance'),
            SegmentedTabs(
              labels: const ['System', 'Light', 'Dark'],
              index: _modes.indexOf(settings.themeMode),
              onChanged: (i) => controller.setThemeMode(_modes[i]),
            ),
          ],
        ),
        Column(
          spacing: Space.md,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader('Portal Pages'),
            SegmentedTabs(
              labels: const ['Portal+', 'AIUB One', 'Original'],
              index: settings.portalLook.index,
              onChanged: (i) => controller.setPortalLook(PortalLook.values[i]),
            ),
            Text(
              'Portal+ uses the pages of the AIUB Portal+ browser extension by '
              'mdrijoanmaruf, and is always light. If something looks wrong or '
              'missing, choose Original to see the page as AIUB made it.',
              style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
            ),
          ],
        ),
        Column(
          spacing: Space.md,
          children: [
            const SectionHeader('Security'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  MenuRow.toggle(
                    icon: Symbols.fingerprint,
                    title: 'Biometric Unlock',
                    subtitle:
                        'Lock the app when you leave it for over a minute',
                    value: settings.biometricLock,
                    onChanged: (on) => _setBiometric(context, ref, on),
                  ),
                  if (defaultTargetPlatform == TargetPlatform.iOS) ...[
                    const CardDivider(),
                    MenuRow.toggle(
                      icon: Symbols.key,
                      title: 'Stay Signed In',
                      subtitle:
                          'Keep your portal session in the Keychain until the '
                          'portal ends it',
                      value: settings.keepSession,
                      onChanged: (on) async {
                        await controller.setKeepSession(on);
                        await ref
                            .read(portalProvider.notifier)
                            .setKeepSession(on);
                      },
                    ),
                  ],
                  if (!signedOut) ...[
                    const CardDivider(),
                    MenuRow(
                      icon: Symbols.logout,
                      title: 'Sign Out',
                      danger: true,
                      onTap: () => confirmSignOut(context, ref),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        Column(
          spacing: Space.md,
          children: [
            const SectionHeader('About'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  MenuRow(
                    icon: Symbols.language,
                    title: 'AIUB Website',
                    onTap: () => openLink(context, AppConfig.websiteUrl),
                  ),
                  const CardDivider(),
                  MenuRow(
                    icon: Symbols.description,
                    title: 'Open Source Licenses',
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'AIUB One',
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'AIUB One is an unofficial app. It is not made or endorsed by '
              'the university. It shows the official AIUB portal, and your '
              'password goes only to that portal.',
              textAlign: TextAlign.center,
              style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}
