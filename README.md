# AIUB One

An unofficial app around the official AIUB student portal, for Android and iOS from one Flutter
codebase.

The app opens the real https://portal.aiub.edu in a WebView. You sign in on AIUB's own login page,
and every record on screen comes from the portal. It has no login form, no sample data and no server
of its own.

## What it adds

- One menu with all the portal's links, notifications, profile, password and sign out
- Three page styles: Portal+, AIUB One and Original
- Downloads that open or share from the phone
- An offline screen that recovers by itself
- An optional fingerprint or face lock

The Portal+ style uses the redrawn pages of the
[AIUB Portal+](https://github.com/mdrijoanmaruf/AIUB-Plus-Extenstion) extension by mdrijoanmaruf.

## Run it

Needs Flutter 3.50 or newer, and an Android phone or emulator (or an iPhone and a Mac).

```
flutter pub get
flutter run
```

It cannot run in a desktop browser: the portal does not allow other pages to embed it.

## Commands

| Task | Command |
| --- | --- |
| Test | `flutter test` |
| Check the code | `flutter analyze` |
| Android test build for phones | `flutter build apk --release --target-platform android-arm64` |

The Portal+ pages have their own build: [tool/portal_plus](tool/portal_plus/README.md).

## Structure

```
lib/
  core/                theme, router, addresses, storage
  shared/widgets/      cards, buttons, glass bars
  features/
    portal/
      domain/          which addresses may open, and the portal's state
      data/            page theme, page reader, downloads, iOS session
      presentation/    the WebView, its controller and the bars around it
    app_lock/          fingerprint or face lock
    settings/
```

How the portal part works, its limits, and what still needs testing:
[docs/PORTAL.md](docs/PORTAL.md). Store releases and iOS builds: [docs/RELEASE.md](docs/RELEASE.md).

Colours, spacing and type come from the Stitch design system. Inter and Source Code Pro are bundled
under the SIL Open Font License.
