# How AIUB One uses the portal

## What was found on the live site

Checked signed out, on 27 December 2026.

| Finding | What the app does |
| --- | --- |
| `/Student` opens for a valid session and otherwise redirects to `/Login` | The app starts there, so the portal decides who is signed in |
| `/Login/Logout` is the portal's logout address | Sign Out opens it, then clears the phone |
| The login form can show a CAPTCHA after 3 failed attempts | Shown and answered on the portal's page, never touched by the app |
| The session cookie has no expiry date and no `Secure` flag | See Sessions below. The app only uses HTTPS |
| `http://portal.aiub.edu` answers without moving to HTTPS | The app upgrades it before loading |
| Login only used `portal.aiub.edu`; no Microsoft or other sign-in service was seen | See Allowed addresses below |
| Pages are built with Bootstrap 3 | The theme styles Bootstrap's classes |
| The certificate for `*.aiub.edu` ends on 2 February 2027 | AIUB must renew it. If not, the app refuses to connect, as browsers do |

Pages behind the login have not been inspected, because that needs a student account.

## Allowed addresses

`lib/features/portal/domain/navigation_policy.dart` decides, in this order:

- HTTPS on `portal.aiub.edu` and other `*.aiub.edu` hosts opens inside the app.
- HTTP on those hosts is upgraded to HTTPS.
- `www.aiub.edu`, other websites, mail and phone links open outside, after asking.
- `javascript:`, `file:`, `content:`, `intent:` and `data:` addresses are refused.

If AIUB ever adds a sign-in service on another domain, add that host here, or sign-in will open in
the browser and not come back.

## Sessions

- The app stores no password and no "signed in" flag. The status in the header is read from the page
  each time.
- **Android** keeps the portal's cookies in the WebView's private storage.
- **iOS** forgets cookies without an expiry date when the app closes. The app copies them unchanged
  into the Keychain and hands them back at the next launch. Settings > Stay Signed In turns this off.
  The plugin cannot restore the `HttpOnly` flag, so page scripts could read that cookie afterwards.
- Neither can outlast the server. When AIUB ends a session, its login page returns. The app does not
  ping the portal to keep a session alive.

## Page styles

Settings > Portal Pages offers three styles: **Portal+**, **AIUB One** and **Original**.
`portal_theme.dart` adds one style element to the page. It changes colours, corners, spacing and
type, and never hides, shows or removes anything. Pages with different HTML keep their own look.
Original adds nothing.

Portal+ also runs the real pages of the
[AIUB Portal+](https://github.com/mdrijoanmaruf/AIUB-Plus-Extenstion) browser extension by
mdrijoanmaruf, version 3.6.3, on `/Student` pages. They are bundled from
[tool/portal_plus](../tool/portal_plus/README.md) and shipped with the app; nothing is loaded from
elsewhere. That README lists what was changed and the open licence question.

- They read the page that the portal sent and draw it again: home, offered courses, results,
  registration, curriculum, accounts, course drop, exam routine, grade reports, profile, password and
  payments. Other pages only get the colours.
- If AIUB changes a page, a redrawn one can come out empty or wrong. Original shows the page as AIUB
  sent it, and is the one to trust.
- They are always light, as in the extension.
- Its CAPTCHA solver is not included. AIUB One never answers a security check for the student.
- Its list of public notices is a link to aiub.edu instead.

They were checked at phone width against stand-in pages with placeholder data, built from the names
the extension looks for. Only tick them in the checklist below after seeing them on the real portal.

## The portal's own menu rows

Except with the Original look, the app hides the portal's slide-out menu and its top bar, and lists
everything in them under Menu: every link under its own heading, notifications, notices, profile,
password and sign out. It hides them only on pages whose links it has just read; otherwise they stay.
Notifications open through the portal's own button, as a card over the page. See
`lib/features/portal/data/portal_bars_script.dart`.

## Security

- Invalid certificates are always refused, with no way past.
- No JavaScript bridge. The app runs its own small scripts and reads their return value.
- Those scripts read whether the login form is present and the links in the page's menus, never form
  fields. The Portal+ pages also restyle the password form, and leave its fields and sending to the
  portal. They send nothing to anyone.
- Files are downloaded by the page itself, so the app does not read cookies for it. They are limited
  to 40 MB, and apps, scripts and web pages are refused. Copies are deleted at the next launch and
  at sign-out.
- WebView access to files, content providers and location is off.

## Known limits

- A file that the portal sends in answer to a form (POST) cannot be saved on Android, because the
  WebView only reports its address.
- Menu links that run JavaScript instead of opening an address are not listed in the app's menu,
  except notifications.
- The unread count in the menu is the portal's own, read when the menu opens.
- Links that open a new window open in the same view.

## Test checklist

Needs a real student account. Only tick what you have seen work.

| Test | Android | iOS |
| --- | --- | --- |
| Sign in on the portal's page | | |
| CAPTCHA after 3 wrong passwords | | |
| Portal+ shows the same courses, grades, fees and exams as Original, page by page | | |
| AIUB One style, light and dark | | |
| The portal's menu rows are hidden on every page, and shown with Original | | |
| Menu lists every link of the portal's own menu | | |
| Notifications: the count, opening the list, opening one, closing it | | |
| Save the routine picture from registration and offered courses | | |
| Close the app fully, reopen after 1 minute: still signed in | | |
| The same after 30 minutes, and the next day | | |
| Session ends: message and login page appear | | |
| Portal's own logout, and Settings > Sign Out | | |
| After sign-out, Back shows nothing personal | | |
| Download and open a file | | |
| Pull down to refresh; scrolling a long page does not refresh | | |
| Airplane mode, then back online | | |
