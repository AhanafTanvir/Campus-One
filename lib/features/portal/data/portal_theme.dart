import 'dart:convert';
import 'dart:ui' show Color;

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/portal_look.dart';

/// The styles for portal pages.
///
/// They only change colours, corners, spacing and type on the Bootstrap 3
/// classes the portal is built from. They never hide, show or move controls,
/// so the CAPTCHA and every form keep working. Classes that are missing from a
/// page are ignored, and removing one style element brings the original back.
abstract final class PortalTheme {
  static const _id = 'aiub-one-theme';
  static const _attribute = 'data-aiub-one';

  /// Adds, updates or, for the original, removes the style.
  static String script(PortalLook look, {bool dark = false}) =>
      '''
(function (css) {
  try {
    var root = document.documentElement, old = document.getElementById('$_id');
    if (!css || location.hostname !== '${AppConfig.portalHost}') {
      if (old) old.remove();
      root.removeAttribute('$_attribute');
      return true;
    }
    if (!old) {
      old = document.createElement('style');
      old.id = '$_id';
      (document.head || root).appendChild(old);
    }
    if (old.textContent !== css) old.textContent = css;
    root.setAttribute('$_attribute', '');
    return true;
  } catch (e) { return false; }
})(${look == PortalLook.original ? 'null' : jsonEncode(css(look, dark: dark))})''';

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  /// The colours of a look, or null for the original.
  static AppColors? colors(PortalLook look, {required bool dark}) =>
      switch (look) {
        // The extension is light only.
        PortalLook.portalPlus => _plusLight,
        PortalLook.aiubOne => dark ? AppColors.dark : AppColors.light,
        PortalLook.original => null,
      };

  static String css(PortalLook look, {required bool dark}) {
    final c = colors(look, dark: dark);
    if (c == null) return '';
    final plus = look == PortalLook.portalPlus;
    if (plus) dark = false;
    // Pages that Portal+ redraws bring their own style.
    final scope = 'html[$_attribute]${plus ? ':not([data-portal-plus])' : ''}';
    final out = StringBuffer();
    // Scoped to one attribute, so the look wins over the portal's own rules
    // and disappears with the attribute.
    void rule(String selectors, String declarations) {
      final scoped = selectors
          .split(',')
          .map((s) => s.trim())
          .map((s) => s == 'html' ? scope : '$scope $s')
          .join(',');
      final body = declarations
          .split(';')
          .map((d) => d.trim())
          .where((d) => d.isNotEmpty)
          .map((d) => '$d!important')
          .join(';');
      out.writeln('$scoped{$body}');
    }

    final primary = _hex(c.primary), onPrimary = _hex(c.onPrimary);
    final surface = _hex(c.surface), background = _hex(c.background);
    final text = _hex(c.onSurface), soft = _hex(c.onSurfaceVariant);
    final line = _hex(c.outlineVariant), tint = _hex(c.surfaceContainer);
    final shadow = dark
        ? '0 8px 24px rgba(0,0,0,.35)'
        : '0 8px 24px rgba(23,74,156,.10)';

    final active = _hex(c.primaryContainer),
        onActive = _hex(c.onPrimaryContainer);

    // Page
    rule('html', 'color-scheme:${dark ? 'dark' : 'light'}');
    rule(
      'body',
      'background-color:$background;color:$text;'
          'font-family:-apple-system,BlinkMacSystemFont,Roboto,"Segoe UI",sans-serif;'
          '-webkit-text-size-adjust:100%',
    );
    rule(
      'h1,h2,h3,h4,h5,h6,label,legend,dt',
      'color:$text;letter-spacing:-.01em',
    );
    rule('p:not([style*="color"])', 'color:$text');
    rule('small,.small,.text-muted,.help-block', 'color:$soft');
    rule('hr', 'border-color:$line');
    rule('a:not([class])', 'color:$primary');

    // Login
    rule(
      '.login-form',
      'position:relative;top:auto;margin:24px auto;width:auto;max-width:420px;'
          'padding:24px 20px;background-color:$surface;border:1px solid $line;'
          'border-radius:24px;box-shadow:$shadow',
    );
    // The page is one centred card, with room at its sides.
    rule('.text-center > .login-form', 'margin-left:16px;margin-right:16px');
    rule(
      'p.aiub_title',
      'color:$primary;font-weight:700;letter-spacing:-.01em',
    );
    rule('.aiub_slogan', 'color:$soft');
    rule('.login_header', 'color:$text;font-weight:600;padding-bottom:12px');
    rule('blockquote', 'border-color:$line;color:$text');

    // Forms
    rule(
      'input.form-control,select.form-control,textarea.form-control',
      'background-color:${dark ? background : surface};color:$text;'
          'border:1px solid ${_hex(c.outline)};border-radius:14px;box-shadow:none;'
          'font-size:16px;line-height:1.4',
    );
    rule(
      'input.form-control,select.form-control',
      'width:100%;height:48px;padding:10px 14px',
    );
    rule(
      'input.form-control:focus,select.form-control:focus,textarea.form-control:focus',
      'border-color:$primary;box-shadow:0 0 0 3px ${_hex(c.primaryContainer)}',
    );
    rule('.form-control::placeholder', 'color:$soft;opacity:1');
    rule(
      '.form-control[disabled],.form-control[readonly]',
      'background-color:$tint;color:$soft',
    );
    rule(
      '.input-group-addon',
      'background-color:$tint;color:$soft;border-color:$line',
    );
    rule('#CaptchaImage', 'border-radius:12px;background-color:#ffffff');

    // Buttons
    rule('.btn', 'border-radius:14px;font-weight:600;text-shadow:none');
    rule('.btn-block', 'width:100%;min-height:48px;font-size:15px');
    rule(
      '.btn-primary,.btn-primary:hover,.btn-primary:focus,.btn-primary:active',
      'background-color:$primary;background-image:none;color:$onPrimary;'
          'border-color:transparent',
    );
    rule(
      '.btn-default',
      'background-color:$surface;background-image:none;color:$primary;border-color:$line',
    );

    // Cards
    rule(
      '.panel,.well,.thumbnail,.modal-content,.popover',
      'background-color:$surface;color:$text;border:1px solid $line;'
          'border-radius:20px;box-shadow:$shadow',
    );
    rule(
      '.panel-heading',
      'background-color:$tint;background-image:none;color:$text;border-color:$line;'
          'border-top-left-radius:19px;border-top-right-radius:19px;font-weight:600',
    );
    rule(
      '.panel-title,.panel-heading a,.panel-heading h3,.panel-heading h4',
      'color:$text',
    );
    rule('.panel-body', 'background-color:transparent;color:$text');
    rule(
      '.panel-footer,.modal-footer,.modal-header',
      'background-color:transparent;border-color:$line;color:$text',
    );
    if (dark) rule('.close', 'color:$text;text-shadow:none;opacity:.8');

    rule('.thumbnail .caption,.caption', 'color:$text');
    rule('.alert a.btn-primary', 'color:$onPrimary;text-decoration:none');
    rule('#main-content', 'border-color:$line');

    // Tables
    rule(
      '.table,.table > thead > tr > th,.table > tbody > tr > th,'
          '.table > tbody > tr > td,.table > tfoot > tr > td',
      'border-color:$line',
    );
    rule('.table', 'color:$text;background-color:transparent');
    rule('.table > thead > tr > th', 'background-color:$tint;color:$text');
    if (dark) {
      rule(
        '.table-striped > tbody > tr:nth-of-type(odd) > td,'
            '.table-striped > tbody > tr:nth-child(odd) > td',
        'background-color:${_hex(c.surfaceContainer)}',
      );
      rule('.table-hover > tbody > tr:hover > td', 'background-color:$tint');
    }

    // Menus
    rule(
      '.navbar,.navbar-default,.navbar-inverse',
      'background-color:$surface;background-image:none;border-color:$line;box-shadow:none',
    );
    rule(
      '.navbar .navbar-brand,.navbar .navbar-nav > li > a,.navbar .navbar-text,'
          '.navbar .navbar-link',
      'color:$text;text-shadow:none',
    );
    rule(
      '.navbar .navbar-nav > .active > a,.navbar .navbar-nav > .open > a',
      'background-color:$tint;color:$primary;border-radius:12px',
    );
    rule(
      '.navbar-toggle',
      'border-color:$line;border-radius:12px;background-color:$tint',
    );
    rule('.navbar-toggle .icon-bar', 'background-color:$primary');
    rule(
      '.dropdown-menu',
      'background-color:$surface;border:1px solid $line;border-radius:16px;box-shadow:$shadow',
    );
    rule('.dropdown-menu > li > a', 'color:$text');
    rule(
      '.dropdown-menu > li > a:hover,.dropdown-menu > li > a:focus,'
          '.dropdown-menu > .active > a',
      'background-color:$tint;background-image:none;color:$primary',
    );
    rule(
      '.list-group-item',
      'background-color:$surface;color:$text;border-color:$line',
    );
    // The course on top of Courses & Results, or the open page in a menu.
    rule(
      '.list-group-item.active',
      'background-color:$active;background-image:none;color:$onActive;border-color:$line',
    );
    rule(
      '.list-group-item.active label,.list-group-item.active h4,'
          '.list-group-item.active em,.list-group-item.active small,'
          '.list-group-item.active p,.list-group-item.active a,'
          'a.list-group-item.active',
      'color:$onActive',
    );
    rule('a.list-group-item:hover', 'background-color:$tint;color:$primary');
    rule('.nav-tabs', 'border-color:$line');
    rule(
      '.nav-tabs > li > a',
      'border-top-left-radius:12px;border-top-right-radius:12px',
    );
    rule(
      '.nav-tabs > li.active > a',
      'background-color:$surface;color:$primary;border-color:$line',
    );
    rule('.nav-pills > li > a', 'border-radius:999px');
    rule(
      '.nav-pills > li.active > a',
      'background-color:$primary;color:$onPrimary',
    );
    rule('.nav > li > a:hover,.nav > li > a:focus', 'background-color:$tint');
    rule('.breadcrumb', 'background-color:$tint;border-radius:12px');
    rule(
      '.pagination > li > a,.pagination > li > span',
      'background-color:$surface;color:$primary;border-color:$line',
    );
    rule(
      '.pagination > .active > a,.pagination > .active > span',
      'background-color:$primary;color:$onPrimary;border-color:$primary',
    );

    // Notifications in the portal's top bar
    rule(
      '#notifications',
      'background-color:$surface;color:$text;border:1px solid $line;'
          'border-radius:16px;box-shadow:$shadow',
    );
    rule('#notifications h3', 'color:$text');

    // Messages. Their meaning stays in their colour.
    rule('.alert', 'border-radius:16px;text-shadow:none');
    void message(String name, Color bg, Color fg) {
      rule(
        '.alert-$name,.bg-$name,.table > tbody > tr.$name > td,.table > tbody > tr > td.$name',
        'background-color:${_hex(bg)};background-image:none;color:${_hex(fg)};border-color:$line',
      );
      rule(
        '.alert-$name a:not(.btn)',
        'color:${_hex(fg)};text-decoration:underline',
      );
    }

    message('success', c.successContainer, c.onSuccessContainer);
    message('info', c.primaryContainer, c.onPrimaryContainer);
    message('warning', c.warningContainer, c.onWarningContainer);
    message('danger', c.errorContainer, c.onErrorContainer);
    rule(
      '.field-validation-error,.validation-summary-errors',
      'color:${dark ? _hex(c.onErrorContainer) : _hex(c.error)}',
    );
    rule('.label,.badge', 'border-radius:999px');

    if (plus) _portalPlus(rule, c);

    if (dark) {
      // The logo is drawn for a white page.
      rule(
        '.navbar-brand img',
        'background-color:#ffffff;border-radius:10px;padding:4px 8px',
      );
      // Parts that carry their own light background keep dark text.
      const light = AppColors.light;
      rule(
        '[style*="background:#f"],[style*="background: #f"],'
            '[style*="background-color:#f"],[style*="background-color: #f"],'
            '[style*="background:white"],[style*="background: white"],'
            '[style*="background-color:white"],[style*="background-color: white"]',
        'color:${_hex(light.onSurface)}',
      );
    }
    return out.toString();
  }

  /// Gradient cards, accent edges and navy headings, after AIUB Portal+.
  static void _portalPlus(
    void Function(String selectors, String declarations) rule,
    AppColors c,
  ) {
    const navy = 'linear-gradient(135deg,#1e3a8a 0%,#2563eb 100%)';
    const card = 'linear-gradient(180deg,#f8fafc 0%,#e0e7ff 100%)';
    const sky = 'linear-gradient(to right,#e0f2fe,#dbeafe)';
    const skyText = '#0369a1';
    final line = _hex(c.outlineVariant);

    rule('.navbar', 'background-image:$card;border-bottom:2px solid #1a73c8');
    rule('.login-form', 'border-top:4px solid #2563eb');
    rule('.panel', 'background-image:$card;border-radius:14px');
    rule(
      '.panel-heading',
      'background-image:$sky;border-top-left-radius:13px;border-top-right-radius:13px',
    );
    rule('.panel-title,.panel-heading a', 'color:$skyText;font-weight:700');
    rule('.panel-primary > .panel-heading', 'background-image:$navy');
    rule(
      '.panel-primary > .panel-heading,.panel-primary > .panel-heading a,'
          '.panel-primary > .panel-heading .panel-title',
      'color:#ffffff',
    );
    rule(
      '.btn-primary,.btn-primary:hover,.btn-primary:focus,.btn-primary:active',
      'background-color:#2563eb;background-image:$navy;color:#ffffff;'
          'box-shadow:0 2px 8px rgba(37,99,235,.25)',
    );
    rule('.alert a.btn-primary', 'color:#ffffff');
    rule('.btn', 'border-radius:10px');
    rule(
      'input.form-control,select.form-control,textarea.form-control',
      'border-radius:10px',
    );

    rule(
      '.table > thead > tr > th,.table > tbody > tr > th',
      'background-color:transparent;background-image:$sky;color:$skyText;'
          'font-weight:700;border-bottom:2px solid $line',
    );

    // The colour of a message moves to its edge.
    rule('.alert', 'border-radius:12px;border-left-width:4px');
    for (final (name, edge) in [
      ('success', c.success),
      ('info', c.primary),
      ('warning', c.warning),
      ('danger', c.error),
    ]) {
      rule('.alert-$name', 'border-left-color:${_hex(edge)}');
    }

    // The menu at the side: one card, with quiet rows.
    rule(
      '#navigation-bar .panel-group',
      'background-image:$card;border:1px solid $line;border-radius:14px',
    );
    rule(
      '#navigation-bar .panel,#navigation-bar .panel-heading,'
          '#navigation-bar .list-group-item',
      'background-color:transparent;background-image:none;border-color:transparent;'
          'box-shadow:none;border-radius:8px',
    );
    rule(
      '#navigation-bar .panel-heading a,#navigation-bar .list-group-item',
      'color:${_hex(c.onSurfaceVariant)};font-weight:600',
    );

    rule(
      '.list-group-item.active',
      'background-color:#2563eb;background-image:$navy;color:#ffffff',
    );
    rule(
      '.list-group-item.active label,.list-group-item.active h4,'
          '.list-group-item.active em,.list-group-item.active small,'
          '.list-group-item.active p,.list-group-item.active a,'
          'a.list-group-item.active',
      'color:#ffffff',
    );

    // Each class in the schedule
    rule(
      '.scheduleTable .col-md-10 > .col-md-6',
      'background-image:$card;border:1px solid $line;border-left:3px solid #2563eb;'
          'border-radius:12px;padding-top:10px;padding-bottom:10px;margin-bottom:8px',
    );
    rule('.scheduleTable .col-md-6 a', 'font-weight:700');

    rule(
      '.pagination > .active > a,.pagination > .active > span',
      'background-color:#2563eb;background-image:$navy;color:#ffffff',
    );
  }

  static const _plusLight = AppColors(
    primary: Color(0xFF2563EB),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDBEAFE),
    onPrimaryContainer: Color(0xFF1E3A8A),
    secondary: Color(0xFF0369A1),
    skyBlue: Color(0xFF3B82F6),
    secondaryContainer: Color(0xFFE0F2FE),
    onSecondaryContainer: Color(0xFF0369A1),
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1E293B),
    onSurfaceVariant: Color(0xFF475569),
    textSecondary: Color(0xFF64748B),
    surfaceContainer: Color(0xFFEFF6FF),
    outline: Color(0xFF93C5FD),
    outlineVariant: Color(0xFFBFDBFE),
    success: Color(0xFF059669),
    successContainer: Color(0xFFDCFCE7),
    onSuccessContainer: Color(0xFF065F46),
    warning: Color(0xFFD97706),
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFF92400E),
    error: Color(0xFFDC2626),
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: Color(0xFF991B1B),
    heroStart: Color(0xFF1E3A8A),
    heroEnd: Color(0xFF2563EB),
    shadow: Color(0x1A1E3A8A),
  );
}
