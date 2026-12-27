# Releasing InkLeaf

Version: set `version: x.y.z+N` in `pubspec.yaml`. `x.y.z` is the version
name, `N` the build number. N must go up with every upload to Google Play or
App Store Connect.

## Before every release

- `.env` is bundled into the app as an asset. Keep only `SUPABASE_URL` and
  `SUPABASE_ANON_KEY` in it. Do not put `GEMINI_API_KEY` or any other secret
  there: anyone can unzip the app and read it. The AI key belongs in the
  Supabase function secrets only.
- Use `flutter build ... --release` (never ship a debug build).

## Android

1. Create the upload key once:
   `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Copy `android/key.properties.example` to `android/key.properties` and fill
   it in. Keep the keystore and `key.properties` out of git (already ignored)
   and back them up.
3. Build:
   - Google Play: `flutter build appbundle --release`
     (`build/app/outputs/bundle/release/app-release.aab`)
   - Direct install: `flutter build apk --release`
4. Without `key.properties` the build is signed with the debug key and a
   warning is printed. Such a build cannot be uploaded to Google Play.

Release builds use R8 (code shrinking and obfuscation). Rules are in
`android/app/proguard-rules.pro`. Upload `build/app/outputs/mapping/release/mapping.txt`
to the Play Console to read crash reports.

## iOS

1. Open `ios/Runner.xcworkspace` once in Xcode, check Signing & Capabilities
   (team `9SMG9PVGVA`, bundle id `com.cookietech.book`).
2. Run `cd ios && pod install` if the Pods are out of date.
3. Build the archive:
   `flutter build ipa --release --export-options-plist=ios/ExportOptions.plist`
4. Upload `build/ios/ipa/*.ipa` with Transporter or
   `xcrun altool --upload-app`.

The app declares `ITSAppUsesNonExemptEncryption = false` (it only uses
HTTPS), so App Store Connect does not ask about export compliance.
