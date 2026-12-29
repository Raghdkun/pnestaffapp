# Releasing PNE Staff

How to ship the app to Google Play and the App Store. The code side is ready;
the items marked **(one-time, owner)** need an account, a key or artwork that
only the owner has.

## Versioning

`version:` in `pubspec.yaml` is `name+build`, for example `1.2.0+14`.

- `name` is what users see (`versionName` / `CFBundleShortVersionString`).
- `build` must go up on **every** store upload (`versionCode` /
  `CFBundleVersion`). Both stores reject a repeated build number.

Shorebird patches do not change the version: a patch attaches to the release
with the same `name+build`.

## One-time setup

### App icon and splash (owner)

The launcher icon is still Flutter's default. Supply a 1024×1024 PNG with no
transparency (the App Store rejects alpha in the icon) at
`assets/branding/app_icon.png`, then:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Both read their settings from `flutter_launcher_icons.yaml` and
`flutter_native_splash.yaml`.

### Android upload key (owner)

```bash
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA \
  -keysize 2048 -validity 10000 -alias upload
cp android/key.properties.example android/key.properties   # fill in passwords
```

Both files are git-ignored. Back them up in the password manager. Enrol in
**Play App Signing** when creating the app in Play Console, so a lost upload
key can be reset.

Without `key.properties`, release APKs are debug-signed (fine for local testing)
and a release App Bundle refuses to build, so an unuploadable `.aab` can't be
produced by mistake.

### iOS signing and push (owner)

1. In Xcode, open `ios/Runner.xcworkspace`, select the Runner target, and set
   the **Team** under Signing & Capabilities (automatic signing).
2. The Push Notifications capability is already declared
   (`aps-environment` in `Runner.entitlements`). Xcode switches it to
   `production` on App Store export; nothing to change.
3. Create an **APNs Authentication Key** (Apple Developer → Keys) and upload it
   in Firebase Console → Project settings → Cloud Messaging → Apple app
   configuration. Without it no push reaches an iPhone.
4. Associated Domains (`applinks:auth.lcportal.cloud`) needs
   `apple-app-site-association` served on that host, as Android App Links need
   `assetlinks.json` with the **Play App Signing** SHA-256 fingerprint.

### Crash reporting

Crashlytics is on for `staging` and `prod` release builds and off in debug and
`dev`. To get readable Dart stack traces from obfuscated builds, upload the
symbols each release:

```bash
firebase crashlytics:symbols:upload --app=<firebase-app-id> build/symbols
```

For native iOS crashes, add the Crashlytics dSYM upload run script (run
`flutterfire configure` once, which offers to add it).

## Building for the stores

Shorebird builds are store builds that can later receive silent patches. Use
them for every store upload; plain `flutter build` output can never be patched.

### Android

```bash
shorebird release android --flavor prod -t lib/main_prod.dart \
  -- --obfuscate --split-debug-info=build/symbols
```

Upload `build/app/outputs/bundle/prodRelease/app-prod-release.aab` to Play
Console (internal testing track first).

### iOS

iOS has no flavor build configurations: select the environment with `-t`.

```bash
shorebird release ios -t lib/main_prod.dart \
  -- --obfuscate --split-debug-info=build/symbols
```

Upload the `.ipa` from `build/ios/ipa/` with Transporter or Xcode Organizer,
then submit through TestFlight.

## Shipping a fix without a store review

Dart-only changes can go out as a silent patch to an existing release:

```bash
shorebird patch android --flavor prod -t lib/main_prod.dart
shorebird patch ios -t lib/main_prod.dart
```

The patch downloads in the background and applies on the next launch (see
`ShorebirdUpdateService`). Native changes (a new plugin, a permission, an
`Info.plist` or Gradle edit) need a new store release.

## Store policy compliance

Checked against the App Review Guidelines (updated 16 Oct 2026) and the Google
Play Developer Policy Center on 29 Dec 2026. Re-check both before each major
release: the rules change several times a year.

### Blockers the owner must clear before the first submission

1. **Privacy policy.** Both stores reject an app without one (App Review
   5.1.1(i); Play User Data policy). Publish it on a public page that needs no
   login, is not a PDF and has no geo-blocking. It must name the developer,
   list what is collected (below), the third parties (Google Firebase), how
   long data is kept, and how an employee asks for deletion. Then:
   - set `AppConstants.privacyPolicyUrl` in
     `lib/core/constants/app_constants.dart` (this shows the link on the login
     screen and in Settings, both currently hidden);
   - enter the same URL in App Store Connect (App Privacy) and Play Console
     (App content > Privacy policy).
2. **Reviewer sign-in** (App Review 2.1(a); Play "App access"). Create a
   permanent test employee on the **production** tenant with at least one
   store, and give its employee ID and password in App Store Connect (App
   Review Information) and Play Console (App content > App access). It must
   not expire, need a one-time code, or be limited to a country or device, and
   the backend must be up during review. English instructions only.
3. **Real artwork** for the icon and splash (App Review 2.3.8: a placeholder
   icon is a metadata rejection).

### Review notes (paste into both consoles)

> PNE Staff is the staff app for employees of businesses on the LC Portal
> platform. Accounts are created by the employer in LC Portal; the app has no
> sign-up. Sign in with the employee ID and password provided. Account and
> data deletion are handled by the employer through LC Portal (accounts are
> not created in the app). Push notifications are optional.

### Store declarations

What leaves the device, so the answers stay consistent across both stores and
`ios/Runner/PrivacyInfo.xcprivacy`:

| Data | Why | Linked to the employee | Play Data safety type | App Store type |
|---|---|---|---|---|
| Employee ID | Sign-in, profile | Yes | Personal info > User IDs | Identifiers > User ID |
| Password | Sign-in (not stored on device) | Yes | (not a data type; sent over HTTPS only) | - |
| App-generated device ID, FCM token | Sessions, push | Yes | Device or other IDs | Identifiers > Device ID |
| Device model, OS, app version | Session list | Yes | App info and performance > Diagnostics | Diagnostics > Other diagnostic data |
| Crash reports (Crashlytics) | Fixing crashes | No | App info and performance > Crash logs | Diagnostics > Crash data |

Name, roles and stores come *from* the backend and are only shown, never sent.
All of it is App functionality. No tracking, no ads, no analytics SDK, no
location, contacts, photos or camera. Data is encrypted in transit (HTTPS).
Play also asks whether users can request deletion: yes, through their
employer (see the review notes).

### What the app already does to comply

- **No placeholder or test UI in store builds** (App Review 2.1(a), 2.2;
  Play minimum functionality). Home shows only real data. The notification
  test buttons and the WorkManager row appear only in the `dev` flavor; keep
  any future developer tools behind `FlavorConfig.isDev`.
- **Background modes match what the app does** (App Review 2.5.4): iOS
  declares only `remote-notification`. Add `fetch`/`processing` together with
  a real background task (steps in `AppDelegate.swift`).
- **Notification permission is asked in context**, once, after the first
  sign-in (`NotificationPermissionPrompt`), and push is never required to use
  the app (App Review 4.5.4). Never put sensitive personal data in a push.
- **Privacy manifest** `ios/Runner/PrivacyInfo.xcprivacy` is in the Runner
  target (tracking off, collected types above, UserDefaults reason CA92.1).
- **Permissions**: only notifications is requested. The merged Android
  manifest also carries workmanager's `FOREGROUND_SERVICE` and
  `FOREGROUND_SERVICE_SHORT_SERVICE`; `shortService` is not a Play
  special-use type, so no declaration form or video is needed. No exact-alarm,
  location, media or contacts permissions.
- **Target API**: targetSdk 36 meets Play's requirement for new apps and
  updates (since 31 Aug 2026).
- **16 KB memory pages** (Play: updates must support them from 1 Feb 2027):
  verified on the prod release build. Every `.so` passes
  `zipalign -c -P 16` and has 16 KB or 64 KB ELF LOAD alignment. Re-check
  after adding a plugin with native code:
  `zipalign -c -P 16 -v 4 app-prod-release.apk`.
- **Account deletion**: neither store requires in-app deletion when accounts
  are not created in the app (App Review 5.1.1(v); Play account deletion
  policy). If self-sign-up is ever added, in-app deletion becomes mandatory
  on both stores.
- **Code push** (App Review 2.5.2, 3.3.1(B) on interpreted code): Shorebird
  patches only Dart code inside the reviewed app. Use patches for fixes and
  small changes, never to add features or change the app's purpose without
  a store review.
- **Encryption**: `ITSAppUsesNonExemptEncryption` is `false` (HTTPS only).

### Distribution choice (owner decision)

The app serves several employers, so a public listing is the usual route and
everything above applies. If one employer ever wants it private, Apple Custom
Apps (Apple Business Manager) and Managed Google Play private apps avoid the
public store; Play then waives the Data safety form and account deletion
rules, but review still applies.
