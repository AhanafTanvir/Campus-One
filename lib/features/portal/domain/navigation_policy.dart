import '../../../core/config/app_config.dart';

/// What to do with an address the portal wants to open.
sealed class NavigationAction {
  const NavigationAction();
}

/// Opens inside the app.
class OpenInside extends NavigationAction {
  const OpenInside();
}

/// Opens inside the app, over HTTPS instead of HTTP.
class OpenSecurely extends NavigationAction {
  const OpenSecurely(this.uri);

  final Uri uri;
}

/// Leaves the app, once the student agrees.
class OpenOutside extends NavigationAction {
  const OpenOutside(this.uri);

  final Uri uri;
}

/// A file the page made itself, to be saved rather than opened.
class SaveFile extends NavigationAction {
  const SaveFile(this.uri);

  final Uri uri;
}

class Refuse extends NavigationAction {
  const Refuse();
}

/// Decides which addresses may be shown inside the app.
///
/// The public login flow only ever uses portal.aiub.edu. Other aiub.edu
/// subdomains are allowed too, so that a future AIUB sign-in service is not
/// cut off. The public website is not part of the portal and opens outside.
abstract final class NavigationPolicy {
  static const _publicSites = {'aiub.edu', 'www.aiub.edu'};

  static bool isPortal(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host == AppConfig.portalHost &&
      uri.port == 443;

  static bool _isTrustedHost(String host) =>
      host.endsWith('.aiub.edu') && !_publicSites.contains(host);

  static bool isTrusted(Uri uri) =>
      uri.scheme == 'https' && uri.port == 443 && _isTrustedHost(uri.host);

  static NavigationAction decide(String url, {bool isMainFrame = true}) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.userInfo.isNotEmpty) return const Refuse();
    if (!isMainFrame) {
      return switch (uri.scheme) {
        'https' || 'about' || 'blob' || 'data' => const OpenInside(),
        _ => const Refuse(),
      };
    }
    switch (uri.scheme) {
      case 'https' when isTrusted(uri):
        return const OpenInside();
      case 'http' when _isTrustedHost(uri.host):
        return OpenSecurely(uri.replace(scheme: 'https', port: 443));
      case 'http' || 'https' when uri.host.isNotEmpty:
        return OpenOutside(uri);
      case 'mailto' || 'tel':
        return OpenOutside(uri);
      case 'blob':
        return SaveFile(uri);
      case 'about' when url == 'about:blank':
        return const OpenInside();
      default:
        // javascript:, intent:, file:, content:, data: and anything unknown.
        return const Refuse();
    }
  }
}
