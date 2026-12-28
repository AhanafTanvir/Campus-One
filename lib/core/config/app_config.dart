/// Fixed addresses. Every portal address here was checked against the live
/// site on 27 December 2026; see docs/PORTAL.md.
abstract final class AppConfig {
  static const portalHost = 'portal.aiub.edu';

  /// Where the app opens. The portal answers with the student's page while the
  /// session is valid, and with its own login page when it is not, so the
  /// portal always decides who is signed in.
  static final portalHome = Uri.https(portalHost, '/Student');

  /// The portal's own logout address.
  static final portalLogout = Uri.https(portalHost, '/Login/Logout');

  static const websiteUrl = 'https://www.aiub.edu';
  static const noticesUrl = 'https://www.aiub.edu/category/notices';
}
