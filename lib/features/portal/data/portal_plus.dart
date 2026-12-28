import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';

/// The pages of the AIUB Portal+ extension by mdrijoanmaruf, built from
/// `tool/portal_plus`. They redraw what the portal's page already shows.
abstract final class PortalPlus {
  static const asset = 'assets/portal_plus/portal_plus.js';

  static const isRunning = 'window.__portalPlus === true';

  /// Whether this is a student page that does not run them yet.
  static const isWanted =
      "location.hostname === '${AppConfig.portalHost}' && "
      r'/^\/student(\/|$)/i.test(location.pathname) && !window.__portalPlus';

  /// Android answers with text, iOS with a number.
  static bool isTrue(Object? result) => '$result' == 'true' || '$result' == '1';
}

final portalPlusProvider = FutureProvider<String>(
  (ref) => rootBundle.loadString(PortalPlus.asset, cache: false),
);
