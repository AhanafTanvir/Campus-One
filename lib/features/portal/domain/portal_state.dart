import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Read from the page on screen each time. Never stored.
enum SessionStatus { unknown, signedIn, signedOut }

/// Why the portal cannot be shown.
enum PortalProblem { offline, timeout, insecure, failed }

/// A link found in the portal's own navigation.
@immutable
class PortalLink {
  const PortalLink(this.title, this.uri, {this.group = ''});

  final String title;
  final Uri uri;

  /// The heading above it in the portal's menu, or empty.
  final String group;

  @override
  bool operator ==(Object other) =>
      other is PortalLink &&
      other.title == title &&
      other.uri == uri &&
      other.group == group;

  @override
  int get hashCode => Object.hash(title, uri, group);
}

@immutable
class PortalState {
  const PortalState({
    this.web,
    this.progress = 0,
    this.loading = true,
    this.opened = false,
    this.canGoBack = false,
    this.atRoot = true,
    this.session = SessionStatus.unknown,
    this.sessionEnded = false,
    this.problem,
    this.links = const [],
    this.notifications = false,
    this.signingOut = false,
  });

  /// The live WebView. Null until it has been created.
  final WebViewController? web;

  /// From 0 to 100.
  final int progress;
  final bool loading;

  /// True once the first page, or the first error, is ready to be seen.
  final bool opened;
  final bool canGoBack;

  /// On the student home or the login page, where an app has no way back.
  final bool atRoot;
  final SessionStatus session;

  /// True when the portal ended the session by itself.
  final bool sessionEnded;
  final PortalProblem? problem;
  final List<PortalLink> links;

  /// The links under their headings, in the portal's order. Those without a
  /// heading are under the empty one.
  Map<String, List<PortalLink>> get linkGroups {
    final groups = <String, List<PortalLink>>{};
    for (final link in links) {
      (groups[link.group] ??= []).add(link);
    }
    return groups;
  }

  /// The page on screen can show the portal's notifications.
  final bool notifications;
  final bool signingOut;

  PortalState copyWith({
    WebViewController? web,
    int? progress,
    bool? loading,
    bool? opened,
    bool? canGoBack,
    bool? atRoot,
    SessionStatus? session,
    bool? sessionEnded,
    PortalProblem? Function()? problem,
    List<PortalLink>? links,
    bool? notifications,
    bool? signingOut,
  }) => PortalState(
    web: web ?? this.web,
    progress: progress ?? this.progress,
    loading: loading ?? this.loading,
    opened: opened ?? this.opened,
    canGoBack: canGoBack ?? this.canGoBack,
    atRoot: atRoot ?? this.atRoot,
    session: session ?? this.session,
    sessionEnded: sessionEnded ?? this.sessionEnded,
    problem: problem == null ? this.problem : problem(),
    links: links ?? this.links,
    notifications: notifications ?? this.notifications,
    signingOut: signingOut ?? this.signingOut,
  );
}
