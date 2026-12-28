import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';
import 'portal_loader.dart';

/// Covers the first load. Starts exactly like the native launch screen, so
/// opening the app looks like one continuous step.
class PortalSplash extends StatelessWidget {
  const PortalSplash({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.light.primary,
    child: Semantics(
      label: 'AIUB One is opening the portal',
      child: Stack(
        alignment: Alignment.center,
        children: [
          const PortalLoader(color: Colors.white, logo: false, size: 208),
          SvgPicture.asset(
            'assets/images/mark.svg',
            width: 96,
            height: 112,
            excludeFromSemantics: true,
          ),
          Positioned(
            left: Space.xl,
            right: Space.xl,
            bottom: 72,
            child: ExcludeSemantics(
              child: Text(
                'Connecting to portal.aiub.edu',
                textAlign: TextAlign.center,
                style: AppText.bodyMd.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
