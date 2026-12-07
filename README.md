# BugTrack — Flutter User Feedback Collection App

A production-ready Flutter application for authenticated device owners to collect structured user feedback with screenshots and videos, persist entries locally in SQLite and Cloud Firestore, store media and CSV exports in Android Scoped Storage (`Downloads`), and protect CSV exports behind biometric or device password authentication.

## Features & Architecture
- **State Management (`flutter_bloc`)**: `AuthBloc`, `FeedbackBloc`, `ExportBloc`, and `ThemeCubit` (Light/Dark mode).
- **Dependency Injection (`get_it`)**: Centralized service registration in `lib/core/services/service_locator.dart`.
- **Authentication**: Google Sign-In via `firebase_auth` + `google_sign_in` (owner-only access, with Offline Preview Mode fallback when Firebase config is absent).
- **Data Persistence**:
  - Local SQLite via `sqflite` (`AppDatabaseService` in `lib/core/services/database_service.dart`) for `device_owners`, `feedback_entries`, and `feedback_media`.
  - Cloud Firestore sync (`CloudFirestoreSyncService` in `lib/core/services/firestore_sync_service.dart`) storing owner profiles and reports under `users/{uid}/feedback/{entryId}`.
- **Scoped Storage & Notifications**:
  - Native Android `MediaStore.Downloads` channel in `MainActivity.kt` paired with `PlatformScopedStorageService`.
  - Requests runtime storage/notification permissions (`WRITE_EXTERNAL_STORAGE` on Android ≤ 12, `POST_NOTIFICATIONS` on Android 13+).
  - Saves media attachments to `Download/PulseFeedback/Media/` and exported CSVs directly to `Download/`, posting a **Download complete** notification that opens the CSV on tap.
- **Biometric Export Gate (`local_auth`)**: Requires fingerprint, face, or device PIN/password before generating and saving the CSV.
- **Branding**: Custom `BugTrack` launcher icon (`mipmap-mdpi` to `mipmap-xxxhdpi`), adaptive light/dark Android launch splash screen, and animated in-app splash screen.

## Five-Screen App Flow + Owner Dashboard
1. **Google Login Screen** (`GoogleLoginScreen`) — Device owner authentication via Google Sign-In + theme toggle.
2. **User Details Screen** (`UserDetailsScreen`) — Collects reporter name, signed-in Google email, 10-digit mobile number, and displays auto-detected device information.
3. **Bug Description Screen** (`BugDescriptionScreen`) — Issue category grid (`App Crash`, `UI/Design Issue`, `Performance Issue`, `Login/Authentication`, `Other`), issue title, detailed description (`0 / 500`), and priority (`Low`, `Medium`, `High`).
4. **Media Collection Screen** (`MediaCollectionScreen`) — Dashed upload dropzone, gallery/camera photo & video picker, 2-column attachment preview grid, and optional notes.
5. **Thank You Screen** (`ThankYouScreen`) — Animated confirmation with submission summary card (`#BT-XXXX`) and 4-second auto-redirect back to User Details.
6. **Owner Dashboard & Export** (`export_bottom_sheet.dart`) — Submissions summary, recent feedback list, biometric verification, CSV export, and **Open CSV** action.

## CSV Export Format
Headers:
```csv
Device Owner,User Details,Bug/Issue,User Device,Description and Media Links
```

## Getting Started

### Prerequisites
- Flutter SDK (`3.44.1` / Dart `3.12.1`)
- Android Studio / Android SDK (minSdk `24`)

### Firebase Setup
1. Create a Firebase project and enable **Google** under **Authentication → Sign-in method** and **Cloud Firestore**.
2. Register Android package `com.example.task` with your debug/release SHA-1 fingerprint.
3. Place `google-services.json` at `android/app/google-services.json` (Gradle automatically applies `com.google.gms.google-services` when present).

### Build & Verify
```sh
flutter pub get
flutter analyze
flutter test
```

#### Optimized Release APKs (Split per ABI with R8 Shrinking)
```sh
flutter build apk --release --split-per-abi
```
Outputs smaller per-architecture APKs (~17–21 MB each) in `build/app/outputs/flutter-apk/` instead of the ~51.7 MB universal APK. For Play Store distribution:
```sh
flutter build appbundle --release
```
