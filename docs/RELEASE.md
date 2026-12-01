# Release guide

## Android

### Signing key (done once, kept outside the repo)
- Upload key: `D:\dev\keys\vytor-upload.jks` (alias `upload`, RSA 2048, valid 10 000 days).
- `app/android/key.properties` points at it and holds the passwords. It is git-ignored, and a
  backup copy is in `D:\dev\keys\key.properties.backup`.
- **Back up `D:\dev\keys` somewhere private (USB drive or password manager).** Without this key,
  you can't publish updates to the same Play listing.
- On a machine without `key.properties` (for example CI), release builds are signed with the
  debug key instead, so builds never fail for lack of the key.

### Build
```powershell
# from app/
flutter build apk --release --split-per-abi --flavor prod -t lib/main_prod.dart   # APKs per CPU
flutter build appbundle --release --flavor prod -t lib/main_prod.dart             # AAB for Play
```
The outputs land in `build/app/outputs/flutter-apk/` and `build/app/outputs/bundle/prodRelease/`.
Check the signature with:
`apksigner verify --print-certs <apk>`, which should show `CN=VYTOR AI`.

The API address for prod is baked in at build time. Pass
`--dart-define=API_BASE_URL=https://your-server` once the backend is deployed. The default
`https://api.vytor.app` is a placeholder. Without a server, the app works fully offline, and
signing in shows "Can't reach the server".

### Google Play checklist
1. Create the app in Play Console (package `com.vytor.ai`) and enrol in Play App Signing, using
   the upload key above.
2. Upload `VYTOR-AI-1.0.0.aab` to an internal testing track first.
3. Store listing: use the icon `docs/brand/icon-512.png`, the screenshots in `docs/screenshots/`
   and the feature graphic `docs/portfolio/1-hero.png` (crop it to 1024 × 500).
4. Data safety form:
   - Health and fitness data is stored on the device.
   - It is synced to the server only when the user creates an account.
   - The AI uses profile data only with consent.
   - Photos never leave the device.
   - Export and delete are available in the app.
5. Health apps declaration: the app gives general fitness information and is not a medical
   device. The disclaimer is shown in onboarding and in Settings.

## iOS (needs a Mac)
The Flutter project includes `ios/`. The app icons are generated
(`ios/Runner/Assets.xcassets/AppIcon.appiconset`). iOS builds can't be made on Windows.

1. On a Mac with Xcode 16+ and CocoaPods, run from `app/`:
   `flutter pub get && cd ios && pod install && cd ..`
2. Open `ios/Runner.xcworkspace` in Xcode. Set the bundle id (for example `com.vytor.ai`) and your
   Apple Developer team under *Signing & Capabilities*.
3. The photo permission texts (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`)
   are already in `ios/Runner/Info.plist`. Notifications need no plist key; permission is asked
   when a reminder is switched on.
4. Run `flutter build ipa --release -t lib/main_prod.dart`, then upload with Xcode Organizer or
   Transporter to TestFlight.
5. The flavors are Android-only for now (iOS uses the prod entry point). Adding iOS schemes for
   dev/prod is in the backlog.

## Backend
See `backend/README.md`. In short:
- Postgres 16 plus `alembic upgrade head`, then `uvicorn app.main:app`.
- In prod, set `ENV=prod`, a 32+ character `JWT_SECRET` (the dev default is refused),
  `DATABASE_URL`, `CORS_ORIGINS` and `GEMINI_API_KEY`.
- `docker compose up` runs the same stack.

## Demo video (owner, on the phone)
No screen recorder is available on the build machine, so record on the phone:
1. Install `VYTOR-AI-1.0.0-arm64.apk` and finish onboarding.
2. Use the phone's screen recorder, or, with USB, run
   `adb shell screenrecord /sdcard/vytor.mp4` and then `adb pull /sdcard/vytor.mp4`.
3. Suggested 45-second script:
   - Home in Men Dark.
   - Tap the Split toggle so the circular reveal plays into Women.
   - Switch to Light.
   - Show the workout week, start a set, then the Nutrition day and the grocery list.
   - Show Progress charts, then ask the AI coach a question.
