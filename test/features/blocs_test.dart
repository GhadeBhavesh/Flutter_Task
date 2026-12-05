import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/services/auth_service.dart';
import 'package:task/core/services/biometric_service.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/device_info_service.dart';
import 'package:task/core/services/media_picker_service.dart';
import 'package:task/features/auth/bloc/auth_bloc.dart';
import 'package:task/features/auth/bloc/auth_event.dart';
import 'package:task/features/auth/bloc/auth_state.dart';
import 'package:task/features/export/bloc/export_bloc.dart';
import 'package:task/features/export/bloc/export_event.dart';
import 'package:task/features/export/bloc/export_state.dart';
import 'package:task/features/feedback/bloc/feedback_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';
import 'package:task/features/feedback/bloc/feedback_state.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockDatabaseService extends Mock implements DatabaseService {}

class _MockMediaPickerService extends Mock implements MediaPickerService {}

class _MockDeviceInfoService extends Mock implements DeviceInfoService {}

class _MockBiometricService extends Mock implements BiometricService {}

class _MockCsvExportService extends Mock implements CsvExportService {}

void main() {
  const owner = DeviceOwner(
    uid: 'uid-1',
    name: 'Device Owner',
    email: 'owner@example.com',
  );

  setUpAll(() {
    registerFallbackValue(
      FeedbackEntry(
        ownerUid: 'uid-1',
        ownerName: 'Device Owner',
        ownerEmail: 'owner@example.com',
        userName: 'User',
        userEmail: 'user@test.com',
        userContact: '1234567',
        bugTitle: 'Bug',
        bugCategory: 'Bug',
        bugSeverity: 'Medium',
        bugDescription: 'Details here',
        userDevice: 'Pixel',
        createdAt: DateTime(2026, 12, 5),
      ),
    );
  });

  group('AuthBloc', () {
    late _MockAuthService authService;

    setUp(() {
      authService = _MockAuthService();
      when(() => authService.isFirebaseConfigured).thenReturn(true);
    });

    blocTest<AuthBloc, AuthState>(
      'emits loading then authenticated on successful Google sign-in',
      build: () {
        when(() => authService.signInWithGoogle()).thenAnswer((_) async => owner);
        return AuthBloc(authService: authService);
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      expect: () => <AuthState>[
        const AuthState(status: AuthStatus.loading, isFirebaseConfigured: true),
        const AuthState(
          status: AuthStatus.authenticated,
          owner: owner,
          isFirebaseConfigured: true,
        ),
      ],
    );
  });

  group('FeedbackBloc', () {
    late _MockDatabaseService db;
    late _MockMediaPickerService mediaPicker;
    late _MockDeviceInfoService deviceInfo;

    setUp(() {
      db = _MockDatabaseService();
      mediaPicker = _MockMediaPickerService();
      deviceInfo = _MockDeviceInfoService();
    });

    blocTest<FeedbackBloc, FeedbackState>(
      'saves user details, bug details, and submits entry to database',
      build: () {
        when(() => deviceInfo.getDeviceSummary())
            .thenAnswer((_) async => 'Pixel 8 (Android 14)');
        when(() => db.insertFeedbackEntry(any())).thenAnswer((_) async => 7);
        when(() => db.getFeedbackCountByOwner(owner.uid))
            .thenAnswer((_) async => 1);
        return FeedbackBloc(
          databaseService: db,
          mediaPickerService: mediaPicker,
          deviceInfoService: deviceInfo,
        );
      },
      act: (bloc) => bloc
        ..add(
          const FeedbackUserDetailsSaved(
            userName: 'Jane',
            userEmail: 'jane@test.com',
            userContact: '5550101',
          ),
        )
        ..add(
          const FeedbackBugDetailsSaved(
            bugTitle: 'Crash on save',
            bugCategory: 'Crash',
            bugSeverity: 'High',
            bugDescription: 'App crashes when saving draft offline.',
          ),
        )
        ..add(const FeedbackSubmitted(owner: owner)),
      expect: () => <Matcher>[
        isA<FeedbackState>().having((s) => s.userName, 'userName', 'Jane'),
        isA<FeedbackState>().having(
          (s) => s.bugTitle,
          'bugTitle',
          'Crash on save',
        ),
        isA<FeedbackState>().having(
          (s) => s.submissionStatus,
          'submissionStatus',
          FeedbackSubmissionStatus.submitting,
        ),
        isA<FeedbackState>()
            .having(
              (s) => s.submissionStatus,
              'submissionStatus',
              FeedbackSubmissionStatus.submitted,
            )
            .having((s) => s.lastSubmittedEntryId, 'entryId', 7)
            .having((s) => s.savedEntriesCount, 'savedEntriesCount', 1),
      ],
    );
  });

  group('ExportBloc', () {
    late _MockBiometricService biometric;
    late _MockDatabaseService db;
    late _MockCsvExportService csvExport;

    setUp(() {
      biometric = _MockBiometricService();
      db = _MockDatabaseService();
      csvExport = _MockCsvExportService();
    });

    blocTest<ExportBloc, ExportState>(
      'blocks export when biometric authentication fails',
      build: () {
        when(() => biometric.authenticateOwner()).thenAnswer(
          (_) async => const BiometricAuthResult(
            authenticated: false,
            errorMessage: 'Fingerprint rejected',
          ),
        );
        return ExportBloc(
          biometricService: biometric,
          databaseService: db,
          csvExportService: csvExport,
        );
      },
      act: (bloc) => bloc.add(const ExportCsvRequested(owner: owner)),
      expect: () => const <ExportState>[
        ExportState(status: ExportStatus.authenticating),
        ExportState(
          status: ExportStatus.failure,
          errorMessage: 'Fingerprint rejected',
        ),
      ],
      verify: (_) {
        verifyNever(() => db.getFeedbackEntriesByOwner(any()));
      },
    );

    blocTest<ExportBloc, ExportState>(
      'exports CSV when biometric authentication succeeds',
      build: () {
        when(() => biometric.authenticateOwner()).thenAnswer(
          (_) async => const BiometricAuthResult(authenticated: true),
        );
        when(() => db.getFeedbackEntriesByOwner(owner.uid)).thenAnswer(
          (_) async => <FeedbackEntry>[
            FeedbackEntry(
              id: 1,
              ownerUid: owner.uid,
              ownerName: owner.name,
              ownerEmail: owner.email,
              userName: 'Jane',
              userEmail: 'jane@test.com',
              userContact: '1234567',
              bugTitle: 'Layout bug',
              bugCategory: 'UI / UX',
              bugSeverity: 'Low',
              bugDescription: 'Minor alignment issue on settings page.',
              userDevice: 'Pixel 8',
              createdAt: DateTime(2026, 12, 5),
            ),
          ],
        );
        when(() => csvExport.exportFeedbackToDownloads(any())).thenAnswer(
          (_) async => const CsvExportResult(
            fileName: 'feedback_export.csv',
            uri: 'content://media/external/downloads/123',
            displayPath: 'Download/PulseFeedback/Exports/feedback_export.csv',
            recordCount: 1,
            usedMediaStore: true,
            csvPreview: 'csv',
          ),
        );
        return ExportBloc(
          biometricService: biometric,
          databaseService: db,
          csvExportService: csvExport,
        );
      },
      act: (bloc) => bloc.add(const ExportCsvRequested(owner: owner)),
      expect: () => <Matcher>[
        isA<ExportState>().having(
          (s) => s.status,
          'status',
          ExportStatus.authenticating,
        ),
        isA<ExportState>().having(
          (s) => s.status,
          'status',
          ExportStatus.exporting,
        ),
        isA<ExportState>()
            .having((s) => s.status, 'status', ExportStatus.success)
            .having((s) => s.result?.recordCount, 'recordCount', 1),
      ],
    );
  });
}
