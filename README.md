# AIUB One

An unofficial app around the official AIUB student portal, for Android and iOS from one Flutter
codebase.

The app opens the real https://portal.aiub.edu in a WebView. You sign in on AIUB's own login page,
and every record on screen comes from the portal. AIUB One adds the controls around it, three page
styles (one with the redrawn pages of the AIUB Portal+ extension by mdrijoanmaruf), downloads, an offline screen and an optional fingerprint lock. It has no login form, no
sample data and no server of its own.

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
