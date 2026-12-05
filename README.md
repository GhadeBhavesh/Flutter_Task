# PulseFeedback — Flutter User Feedback Collection App

A clean, animated Flutter application for authenticated device owners to collect structured user feedback with screenshots/videos, persist everything in local SQLite, store media and CSV exports in Android Scoped Storage (`Downloads`), and guard CSV exports behind biometric / device password authentication.

## Architecture
- **State Management**: `flutter_bloc` (`AuthBloc`, `FeedbackBloc`, `ExportBloc`)
- **Dependency Injection**: `get_it` (`lib/core/services/service_locator.dart`)
- **Local Persistence**: `sqflite` via dedicated `DatabaseService` (`lib/core/services/database_service.dart`)
- **Authentication**: `firebase_auth` + `google_sign_in` (`lib/core/services/auth_service.dart`)
- **Scoped Storage**: Native Android `MediaStore.Downloads` channel (`MainActivity.kt` + `ScopedStorageService`) saving media to `Download/PulseFeedback/Media` and CSV exports to `Download/PulseFeedback/Exports`
- **Biometric Gate**: `local_auth` (`biometricOnly: false` supporting fingerprint/face + device password/PIN)

## Five-Screen Flow
1. **Google Login Screen** (`GoogleLoginScreen`) — Authenticates the device owner via Google Sign-In + Firebase Auth.
2. **User Details Screen** (`UserDetailsScreen`) — Collects user name, email, and contact number; includes owner badge, biometric CSV Export button, and Sign Out.
3. **Bug Description Screen** (`BugDescriptionScreen`) — Collects category, severity, summary, and detailed issue description.
4. **Media Collection Screen** (`MediaCollectionScreen`) — Attaches gallery images, camera photos, or videos into Scoped Storage and submits to SQLite.
5. **Thank You Screen** (`ThankYouScreen`) — Animated confirmation that automatically redirects back to `UserDetailsScreen`.

## CSV Export Format
Headers:
`Device Owner,User Details,Bug/Issue,User Device,Description and Media Links`

## Firebase Setup (for Google Sign-In)
1. Create a Firebase project and enable **Google** under *Authentication → Sign-in method*.
2. Register Android package `com.example.task` with your debug/release SHA-1 fingerprint.
3. Download `google-services.json` and place it in `android/app/google-services.json`.
   (The Gradle build automatically applies `com.google.gms.google-services` when `google-services.json` is present.)
