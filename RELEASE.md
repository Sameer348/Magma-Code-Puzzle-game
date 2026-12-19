# Magma Core – Release guide

Offline 2D puzzle game (Flutter 3.47 + Flame 1.38). No ads, no login, no
analytics, no network, no in-app purchases.

| | Android | iOS |
|---|---|---|
| ID | `com.magmapuzzle.lavaflow.coregame` | `com.libaasmahal.magmacore` |
| Version | `version:` in `pubspec.yaml` (1.0.0+1) | same |
| Target / min | targetSdk 36, minSdk 24 | iOS 15.0+ |
| Orientation | portrait | portrait (iPad: full screen) |

## Project layout

```
lib/
  main.dart, app/ (app, routes, theme)
  models/level.dart            level data model (pure Dart)
  game/systems/magma_rules.dart  game rules (pure Dart)
  game/systems/solver.dart     BFS solver: proves levels, sets par, detects "trapped"
  game/magma_core_game.dart    Flame game; components/ and effects/
  screens/                     splash, home, worlds, levels, gameplay, settings, credits
  services/                    local_storage, audio_service, level_service
  widgets/
assets/levels/world1..5.json   100 levels (20 per world)
assets/audio/                  synthesised sounds + music
tool/                          generate_levels.dart, generate_audio.dart, make_icons.py
```

Regenerate content (optional): `dart run tool/generate_levels.dart`,
`dart run tool/generate_audio.dart`, `python3 tool/make_icons.py`.

## Tests

```bash
flutter analyze
flutter test
```

`test/levels_test.dart` runs the solver on all 100 levels: every level must be
winnable with all crystals inside its heat budget.

## Android (Google Play)

1. Upload keystore: `android/app/upload-keystore.jks` (alias `upload`), read
   through `android/key.properties`. Both are git-ignored; a backup copy is in
   `~/Documents/MagmaCoreKeystoreBackup/`. Keep that backup somewhere safe
   (password manager / offline drive). Losing it means you cannot update the
   app unless Play App Signing resets the upload key.
   To create a new one instead:
   ```bash
   keytool -genkeypair -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   and write `android/key.properties`:
   ```
   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=upload-keystore.jks
   ```
2. Bump `version:` in `pubspec.yaml` (build number must grow every upload).
3. Build:
   ```bash
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab`.
   Without `key.properties` the build is debug-signed and Play will reject it.
4. Play Console: create app → upload the AAB to Internal testing first →
   enrol in Play App Signing.

## iOS (App Store Connect)

1. `open ios/Runner.xcworkspace` → Runner target → Signing & Capabilities →
   choose your Team; bundle ID `com.libaasmahal.magmacore`.
2. Create the app in App Store Connect with the same bundle ID.
3. ```bash
   flutter build ipa --release
   ```
   or in Xcode: Product → Destination "Any iOS Device" → Product → Archive →
   Distribute App → App Store Connect → Upload.
4. In App Store Connect pick the build, fill metadata, submit for review.

## Store assets (`store/`)

- `STORE_LISTING.md` – titles, descriptions, keywords, categories, content rating,
  Data safety and App Privacy answers for both stores.
- `ios/screenshots/iphone_6.9`, `ios/screenshots/ipad_13`,
  `android/screenshots/phone`, `android/screenshots/tablet_10` – 8 captioned shots each.
- `android/feature_graphic_1024x500.png`, `android/icon_512.png`, `ios/app_store_icon_1024.png`.
- `legal/privacy_policy.pdf|html`, `legal/terms_of_service.pdf|html` – same text as the app.
- `raw/` – plain simulator captures the captioned shots are built from.

Regenerate:

```bash
python3 tool/make_store_art.py
dart run tool/make_legal.dart
for f in privacy_policy terms_of_service; do "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --no-pdf-header-footer --print-to-pdf="$PWD/store/legal/$f.pdf" "file://$PWD/store/legal/$f.html"; done
```

## Privacy / permissions audit

- Android release manifest: **no** `uses-permission` entries (INTERNET is only
  in the debug/profile manifests for Flutter dev tools). `allowBackup=false`
  plus data-extraction rules, so progress is never copied to the cloud.
- iOS Info.plist: no usage-description keys, no tracking, no ATT,
  `ITSAppUsesNonExemptEncryption = false`.
- Dependencies: flame, audioplayers, shared_preferences – none collect data.
- Data stored: level stars/score/crystals and settings in SharedPreferences
  (UserDefaults on iOS), on the device only.
- App Store privacy label: **Data Not Collected**. Play Data safety: **No data
  collected or shared**.

## Pre-submission checklist (developer)

Not done by the build. Approval by Apple/Google is not guaranteed.

- [ ] Final app name, IDs and developer name (Credits says "The Magma Core team")
- [ ] Privacy policy URL (required by both stores even for no-data apps)
- [ ] Support URL / email
- [ ] Screenshots: iPhone 6.9", iPad 13" (iPad is supported), Play phone + 1024×500 feature graphic
- [ ] Store description, keywords, category (Games › Puzzle), age rating questionnaire
- [ ] Availability: exclude China mainland if that is your policy
- [ ] Test on a real Android phone and a real iPhone (sound, haptics, backgrounding)
- [ ] Play: Data safety form, content rating, target audience, Internal test track
- [ ] App Store: privacy label "Data Not Collected", export compliance (No)
- [ ] Back up the upload keystore and its password
- [ ] Consider a stronger keystore password before the first Play upload
