import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task/app/app.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/services/auth_service.dart';
import 'package:task/core/services/biometric_service.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/device_info_service.dart';
import 'package:task/core/services/firestore_sync_service.dart';
import 'package:task/core/services/media_picker_service.dart';
import 'package:task/core/services/scoped_storage_service.dart';
import 'package:task/core/services/service_locator.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockDatabaseService extends Mock implements DatabaseService {}

class _MockMediaPickerService extends Mock implements MediaPickerService {}

class _MockDeviceInfoService extends Mock implements DeviceInfoService {}

class _MockBiometricService extends Mock implements BiometricService {}

class _MockScopedStorageService extends Mock implements ScopedStorageService {}

class _MockFirestoreSyncService extends Mock implements FirestoreSyncService {}

void main() {
  late _MockAuthService authService;
  late _MockDatabaseService databaseService;
  late _MockMediaPickerService mediaPickerService;
  late _MockDeviceInfoService deviceInfoService;
  late _MockBiometricService biometricService;
  late _MockScopedStorageService scopedStorageService;
  late _MockFirestoreSyncService firestoreSyncService;

  const owner = DeviceOwner(
    uid: 'owner-1',
    name: 'Alex Owner',
    email: 'alex@owner.com',
  );

  setUpAll(() {
    registerFallbackValue(
      FeedbackEntry(
        ownerUid: 'owner-1',
        ownerName: 'Alex Owner',
        ownerEmail: 'alex@owner.com',
        userName: 'Sam',
        userEmail: 'sam@test.com',
        userContact: '12345678',
        bugTitle: 'Button misaligned',
        bugCategory: 'UI / UX',
        bugSeverity: 'Medium',
        bugDescription: 'Button overflows on narrow viewport.',
        userDevice: 'Pixel 8',
        createdAt: DateTime(2026, 12, 5),
      ),
    );
  });

  setUp(() async {
    await getIt.reset();
    authService = _MockAuthService();
    databaseService = _MockDatabaseService();
    mediaPickerService = _MockMediaPickerService();
    deviceInfoService = _MockDeviceInfoService();
    biometricService = _MockBiometricService();
    scopedStorageService = _MockScopedStorageService();
    firestoreSyncService = _MockFirestoreSyncService();

    when(() => authService.isFirebaseConfigured).thenReturn(true);
    when(() => authService.getCurrentOwner()).thenAnswer((_) async => null);
    when(() => authService.signInWithGoogle()).thenAnswer((_) async => owner);
    when(() => databaseService.getFeedbackCountByOwner(owner.uid))
        .thenAnswer((_) async => 0);
    when(() => databaseService.insertFeedbackEntry(any()))
        .thenAnswer((_) async => 1);
    when(() => deviceInfoService.getDeviceSummary())
        .thenAnswer((_) async => 'Google Pixel 8 (Android 14)');
    when(() => firestoreSyncService.syncFeedbackEntry(any()))
        .thenAnswer((_) async {});

    getIt
      ..registerSingleton<AuthService>(authService)
      ..registerSingleton<DatabaseService>(databaseService)
      ..registerSingleton<MediaPickerService>(mediaPickerService)
      ..registerSingleton<DeviceInfoService>(deviceInfoService)
      ..registerSingleton<BiometricService>(biometricService)
      ..registerSingleton<ScopedStorageService>(scopedStorageService)
      ..registerSingleton<FirestoreSyncService>(firestoreSyncService)
      ..registerSingleton<CsvExportService>(
        CsvExportService(scopedStorageService: scopedStorageService),
      );
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets(
    'completes 5-screen flow from Google Login through Thank You redirect',
    (tester) async {
      await tester.pumpWidget(const PulseFeedbackApp());
      await tester.pump(const Duration(milliseconds: 600));

      // Screen 1: Google Login Screen
      expect(find.text('Continue with Google'), findsOneWidget);
      await tester.tap(find.text('Continue with Google'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));

      // Screen 2: User Details Screen (email pre-filled from signed-in owner)
      expect(find.text("Let's Get Started"), findsOneWidget);
      expect(find.text('alex@owner.com'), findsOneWidget);
      final userFields = find.byType(TextFormField);
      await tester.enterText(userFields.at(0), 'Sam Tester');
      await tester.enterText(userFields.at(2), '9876543210');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Screen 3: Bug Description Screen
      expect(find.text('Report an Issue'), findsOneWidget);
      final bugFields = find.byType(TextFormField);
      await tester.enterText(bugFields.at(0), 'Checkout freeze');
      await tester.enterText(
        bugFields.at(1),
        'Tapping Pay freezes the screen for 5 seconds.',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Screen 4: Media Collection Screen
      expect(find.text('Add Supporting Media'), findsOneWidget);
      await tester.tap(find.text('Submit Feedback'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Screen 5: Thank You Screen
      expect(find.text('Feedback Submitted!'), findsOneWidget);

      // Auto-redirect after 4 seconds back to User Details Screen
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text("Let's Get Started"), findsOneWidget);
      verify(() => databaseService.insertFeedbackEntry(any())).called(1);
    },
  );
}
