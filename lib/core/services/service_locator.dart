import 'package:get_it/get_it.dart';
import 'package:task/core/services/auth_service.dart';
import 'package:task/core/services/biometric_service.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/device_info_service.dart';
import 'package:task/core/services/firestore_sync_service.dart';
import 'package:task/core/services/media_picker_service.dart';
import 'package:task/core/services/scoped_storage_service.dart';

final GetIt getIt = GetIt.instance;

/// Registers all core services via `get_it` Dependency Injection.
Future<void> configureDependencies({
  required bool isFirebaseConfigured,
}) async {
  if (getIt.isRegistered<DatabaseService>()) {
    await getIt.reset();
  }

  final databaseService = AppDatabaseService();
  await databaseService.initialize();

  getIt
    ..registerSingleton<DatabaseService>(databaseService)
    ..registerLazySingleton<ScopedStorageService>(
      PlatformScopedStorageService.new,
    )
    ..registerLazySingleton<BiometricService>(LocalAuthBiometricService.new)
    ..registerLazySingleton<DeviceInfoService>(PlatformDeviceInfoService.new)
    ..registerLazySingleton<FirestoreSyncService>(
      () => CloudFirestoreSyncService(
        isFirebaseConfigured: isFirebaseConfigured,
      ),
    )
    ..registerLazySingleton<AuthService>(
      () => FirebaseGoogleAuthService(
        databaseService: getIt<DatabaseService>(),
        firestoreSyncService: getIt<FirestoreSyncService>(),
        isFirebaseConfigured: isFirebaseConfigured,
      ),
    )
    ..registerLazySingleton<MediaPickerService>(
      () => DeviceMediaPickerService(
        scopedStorageService: getIt<ScopedStorageService>(),
      ),
    )
    ..registerLazySingleton<CsvExportService>(
      () => CsvExportService(
        scopedStorageService: getIt<ScopedStorageService>(),
      ),
    );
}
