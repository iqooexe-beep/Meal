# MMS — Meal Management System

Offline-first Flutter application for monthly shared-meal management.

## Architecture

- `lib/main.dart` — application shell, navigation, theme and screen composition.
- `lib/data/store.dart` — SQLite persistence, schema upgrades and transactional meal-session writes.
- `assets/mms_logo.png` — application and PDF report branding.
- `.github/workflows/build-apk.yml` — generates the Android host project when needed, validates Dart and builds a release APK.

The database remains entirely local. No Firebase SDK, cloud login or synchronization is included.

## Current capabilities

- Month-scoped members and financial entries persisted in SQLite.
- Add/edit/delete members and financial entries; member monthly profile summary.
- Separate deposit, Bazar and Extra/Bibid records. Bazar records include purchaser, description, amount and date.
- Daily Lunch, Dinner or Both bulk meal entry, default quantity 1, per-member +/- controls, Select All, Clear All, Save All and duplicate-session update behavior.
- 70-meal monthly validation on bulk meal saves.
- Arctic cyan/ice-blue Material 3 interface, light/dark themes and persistent theme preference.
- Monthly Excel workbook with five report sheets.
- Four selectable PDF report styles, logo, financial summaries, numeric balances, generation date and page numbers.
- Explicit monthly reset; previous months are retained unless reset is explicitly selected.

## Build APK

Requires Flutter stable, Dart and Android SDK/command-line tools.

```bash
flutter create . --platforms=android --project-name mms
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --release
```

APK: `build/app/outputs/flutter-apk/app-release.apk`.

The GitHub Actions workflow runs these validation/build steps and uploads the APK artifact. The repository ZIP does not include a generated `android/` directory; CI creates the standard Flutter Android host project before building.

## Notes

- Existing database rows are migrated in place; the schema adds a Bazar purchaser field.
- Meal session writes update an existing member/date/session row rather than creating a duplicate.
- Monthly member records are month-scoped as in the supplied v1 repository.

Excel worksheet names cannot contain `/` under the Excel file format rules, so the requested `Extra / Bibid Records` sheet is named `Extra - Bibid Records` in the generated workbook.

## Known follow-up work

- The original repository supplied only one compressed UI source file. Persistence has been separated into `lib/data/store.dart`, but a complete screen-by-screen extraction into dedicated feature modules remains a follow-up refactor.
- Member records are still month-scoped, matching the original database model. The member profile summarizes the selected month; cross-month member identity and consolidated lifetime history are not yet implemented.
- The 70-meal validation is enforced on new bulk meal saves. Existing over-limit totals are flagged in the monthly list for review; historical rows are not silently modified.
- The ZIP is source-only and does not contain generated Android Gradle files. The updated CI workflow creates the Android host project and performs the release build.
