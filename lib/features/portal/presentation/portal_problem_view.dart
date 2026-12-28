import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/states.dart';
import '../domain/portal_state.dart';

/// Shown instead of the WebView's own error page.
class PortalProblemView extends StatelessWidget {
  const PortalProblemView({
    super.key,
    required this.problem,
    required this.onRetry,
  });

  final PortalProblem problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (problem) {
      PortalProblem.offline => (
        Symbols.wifi_off,
        'No connection to the portal',
        'Check your internet. The portal opens again by itself once you are '
            'back online.',
      ),
      PortalProblem.timeout => (
        Symbols.hourglass_disabled,
        'The portal is taking too long',
        'It may be busy, for example during registration. Try again.',
      ),
      PortalProblem.insecure => (
        Symbols.gpp_bad,
        'This connection is not secure',
        'The portal could not prove its identity, so AIUB One stopped before '
            'sending anything. Try another network. Public Wi-Fi often causes '
            'this.',
      ),
      PortalProblem.failed => (
        Symbols.cloud_off,
        'The portal could not be opened',
        'Something went wrong while loading the page. Try again.',
      ),
    };
    return ColoredBox(
      color: context.colors.background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: MessageCard(
              icon: icon,
              title: title,
              message: message,
              action: 'Try again',
              onAction: onRetry,
            ),
          ),
        ),
      ),
    );
  }
}
