import 'dart:ui' show Color;

/// The two rows the portal puts on top of its own pages, which the app's Menu
/// replaces: the button of its slide-out menu, and its bar with notifications,
/// password, logout and profile.
abstract final class PortalBars {
  /// Hides or shows both rows. Only run with [hide] once the app has read the
  /// page's links, so that nothing gets out of reach.
  static String script({required bool hide}) =>
      '''
(function () {
  try {
    var root = document.documentElement;
    if (!$hide) { root.removeAttribute('data-aiub-one-menu'); return; }
    if (!document.getElementById('aiub-one-menu')) {
      var style = document.createElement('style');
      style.id = 'aiub-one-menu';
      style.textContent = 'html[data-aiub-one-menu] [data-aiub-one-row]{display:none!important}';
      document.head.appendChild(style);
    }
    var mark = function (e) { if (e) e.setAttribute('data-aiub-one-row', ''); };
    // The slide-out menu floats over the page together with its button.
    var opener = document.querySelector('a[data-toggle="drawer"]');
    mark(opener && opener.closest('.drawer'));
    var bar = document.querySelector('.topbar-container');
    bar = bar && bar.closest('nav');
    mark(bar);
    // The empty room the portal leaves for that button above its bar.
    for (var e = bar && bar.previousElementSibling; e; e = e.previousElementSibling) {
      if (e.matches('.hidden-lg') && !e.textContent.trim() &&
          !e.querySelector('a,button,input,select,img')) mark(e);
    }
    root.setAttribute('data-aiub-one-menu', '');
  } catch (e) {}
})()''';

  /// How many notifications are new, as the portal itself counts them.
  static const unread = '''
(function () {
  var counter = document.getElementById('noti_Counter');
  return parseInt(counter && counter.textContent, 10) || 0;
})()''';

  /// Opens the portal's own notification list as a card over the page, through
  /// the portal's own button, so it also marks them as seen.
  static String openNotifications(Color background) {
    final rgb = (background.toARGB32() & 0xffffff)
        .toRadixString(16)
        .padLeft(6, '0');
    return '''
(function () {
  try {
    var list = document.getElementById('notifications');
    var button = document.querySelector('#noti_Button [ng-click]') ||
        document.getElementById('noti_Button');
    if (!list || !button) return false;
    if (document.getElementById('aiub-one-shade')) return true;
    var set = function (e, css) {
      for (var k in css) e.style.setProperty(k, css[k], 'important');
    };
    // Out of the hidden bar. Its AngularJS and jQuery handlers move along.
    if (list.parentNode !== document.body) document.body.appendChild(list);
    set(list, {
      position: 'fixed', left: '12px', right: '12px', bottom: '12px', top: 'auto',
      width: 'auto', 'min-width': '0', 'max-width': '560px', margin: '0 auto',
      'max-height': '80vh', 'overflow-y': 'auto', 'z-index': '10050',
      'border-radius': '16px', 'background-color': '#$rgb'
    });
    list.style.display = 'none';
    var shade = document.createElement('div');
    shade.id = 'aiub-one-shade';
    shade.style.cssText = 'position:fixed;top:0;right:0;bottom:0;left:0;z-index:10040;background:rgba(10,20,45,.5)';
    document.body.appendChild(shade);
    button.click();
    var done = false;
    var close = function () {
      if (done) return;
      done = true;
      watch.disconnect();
      shade.remove();
      list.style.display = 'none';
    };
    var hidden = function () { return getComputedStyle(list).display === 'none'; };
    var watch = new MutationObserver(function () { if (hidden()) close(); });
    shade.addEventListener('click', close);
    setTimeout(function () {
      if (done) return;
      if (hidden()) list.style.display = 'block';
      list.style.opacity = '';
      var counter = document.getElementById('noti_Counter');
      if (counter) counter.textContent = '';
      // The list's own Close, or opening a message, also takes the shade away.
      watch.observe(list, { attributes: true, attributeFilter: ['style', 'class'] });
    }, 500);
    return true;
  } catch (e) { return false; }
})()''';
  }
}
