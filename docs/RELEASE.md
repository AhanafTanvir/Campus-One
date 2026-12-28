# Releasing AIUB One

## Before any store release

- [ ] Written permission from AIUB to use its name. Stores remove apps that look official and are not.
- [ ] The checklist in [PORTAL.md](PORTAL.md) passes on a real phone with a real account.
- [ ] Apple may reject apps that mainly show a website (guideline 4.2). Permission from AIUB helps here too.
- [ ] Your own app ID, if you do not want `com.aiubone.aiub_one` / `com.aiubone.aiubOne`. It cannot change after publishing.
- [ ] A privacy policy at a public address.

## Android

1. Create a signing key once, and keep a safe copy. Without it you cannot update the app.

   ```
   keytool -genkey -v -keystore %USERPROFILE%\aiub-one.jks -keyalg RSA -keysize 2048 -validity 10000 -alias aiubone
   ```

2. Create `android/key.properties`. Git ignores it.

   ```
   storeFile=C:/Users/you/aiub-one.jks
   storePassword=...
   keyAlias=aiubone
   keyPassword=...
   ```

3. Build for the Play Store:

   ```
   flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
   ```

Without `key.properties`, release builds are signed with the debug key. They install for testing,
but the Play Store refuses them.

## iOS

Apple only allows iOS builds on a Mac with Xcode, or a cloud Mac such as Codemagic or GitHub Actions.

1. Copy the project to the Mac and run `flutter pub get`.
2. Open `ios/Runner.xcworkspace`. Under Runner > Signing & Capabilities, choose your team.
3. Run `flutter build ipa --release`, then upload the file with Apple's Transporter app.

## Each release

1. Raise `version` in `pubspec.yaml`, for example `1.0.1+2`.
2. Run `dart format .`, `flutter analyze` and `flutter test`.
3. On a real phone, check: the checklist in [PORTAL.md](PORTAL.md), the biometric lock and dark mode.
