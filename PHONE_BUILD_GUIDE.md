# Build the MMS Android APK from a phone

1. Upload the contents of this repository to the root of your GitHub repository, including the hidden `.github/workflows/build-apk.yml` workflow and `assets/mms_logo.png`.
2. Open the repository's **Actions** tab.
3. Select **Build MMS APK** and tap **Run workflow** (or push to `main`).
4. Wait for the workflow to finish. It generates the standard Android host project, downloads Flutter packages, formats and analyzes Dart code, runs tests, and builds the release APK.
5. Open the completed workflow run, find **Artifacts**, and download **MMS-Android-APK**.
6. Extract the artifact ZIP and install `app-release.apk` on your Android device. Android may ask you to allow installation from the file manager/browser used to download it.

## Local build commands

```bash
flutter create . --platforms=android --project-name mms
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --release
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`.

The uploaded source ZIP does not contain the generated `android/` platform directory. GitHub Actions creates it from the Flutter SDK before building. No Firebase configuration or cloud credentials are needed.
