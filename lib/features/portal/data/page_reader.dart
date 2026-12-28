import 'dart:convert';

import '../domain/navigation_policy.dart';
import '../domain/portal_state.dart';

/// What the app learns from a portal page: whether it is the login page, and
/// which links its own menus offer. Nothing else is read, and nothing is kept
/// after the app closes.
class PageFacts {
  const PageFacts({
    required this.session,
    required this.links,
    this.notifications = false,
    this.browserError = false,
  });

  final SessionStatus session;
  final List<PortalLink> links;

  /// The page carries the portal's own notification list.
  final bool notifications;

  /// The WebView shows its own error page instead of the portal.
  final bool browserError;
}

abstract final class PageReader {
  static const script = r'''
(function () {
  try {
    var logout = /log-?\s?(out|off)|sign-?\s?out/i;
    var menus = 'nav,aside,header,.navbar,.nav,.sidebar,#sidebar,.dropdown-menu,.list-group,.panel-group,[class*="sidebar"],[class*="menu"]';
    var out = false, seen = {}, links = [];
    var all = document.querySelectorAll('a[href]');
    for (var i = 0; i < all.length; i++) {
      var a = all[i];
      if (a.protocol !== 'https:' || a.host !== location.host) continue;
      var text = (a.textContent || '').replace(/\s+/g, ' ').trim() ||
          a.title || a.getAttribute('aria-label') || '';
      if (logout.test(a.pathname) || logout.test(text)) { out = true; continue; }
      var raw = a.getAttribute('href');
      if (raw.charAt(0) === '#' || text.length < 2 || text.length > 60) continue;
      // Links in the page itself stay there. Only its menus are listed.
      if (!a.closest(menus) || a.closest('#main-content')) continue;
      var url = a.href.split('#')[0];
      var panel = a.closest('.panel');
      var head = panel && panel.querySelector('.panel-heading');
      var group = head ? head.textContent.replace(/\s+/g, ' ').trim() : '';
      if (/^\/student\/home\/profile\/?$/i.test(a.pathname)) text = 'My Profile';
      // The bar repeats some links without a heading. The headed one counts.
      var known = seen[url];
      if (known && (known[2] || !group)) continue;
      if (known) links.splice(links.indexOf(known), 1);
      if (links.length >= 80) continue;
      links.push(seen[url] = [text, url, group]);
    }
    if (document.querySelector('form[action*="logout" i],form[action*="logoff" i]')) out = true;
    return JSON.stringify({
      login: !!document.getElementById('loginForm'),
      err: location.protocol === 'chrome-error:',
      path: location.pathname, out: out, links: links,
      bell: !!(document.getElementById('noti_Button') && document.getElementById('notifications'))
    });
  } catch (e) { return '{}'; }
})()''';

  static PageFacts parse(Object? result) {
    final json = decode(result);
    final path = '${json['path'] ?? ''}'.toLowerCase();
    final session = json['login'] == true || path == '/login'
        ? SessionStatus.signedOut
        // /Student sends anyone without a session to the login page.
        : json['out'] == true ||
              path == '/student' ||
              path.startsWith('/student/')
        ? SessionStatus.signedIn
        : SessionStatus.unknown;
    return PageFacts(
      browserError: json['err'] == true,
      session: session,
      links: session == SessionStatus.signedIn
          ? _links(json['links'])
          : const [],
      notifications: session == SessionStatus.signedIn && json['bell'] == true,
    );
  }

  static List<PortalLink> _links(Object? raw) => [
    if (raw is List)
      for (final entry in raw)
        if (entry case [
          final String title,
          final String url,
          final String group,
        ])
          if (Uri.tryParse(url) case final uri?
              when NavigationPolicy.isPortal(uri))
            PortalLink(title, uri, group: group),
  ];

  /// Android returns a JSON string in quotes, iOS returns it as it is.
  static Map<String, dynamic> decode(Object? result) {
    try {
      Object? value = result;
      for (var i = 0; i < 2 && value is String; i++) {
        value = jsonDecode(value);
      }
      return value is Map<String, dynamic> ? value : const {};
    } on FormatException {
      return const {};
    }
  }
}
