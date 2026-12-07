import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/core/services/biometric_service.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/scoped_storage_service.dart';
import 'package:task/features/export/bloc/export_event.dart';
import 'package:task/features/export/bloc/export_state.dart';

class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc({
    required this._biometricService,
    required this._databaseService,
    required this._csvExportService,
  }) : super(const ExportState()) {
    on<ExportCsvRequested>(_onExportCsvRequested);
    on<ExportReset>(_onExportReset);
  }

  final BiometricService _biometricService;
  final DatabaseService _databaseService;
  final CsvExportService _csvExportService;

  Future<void> _onExportCsvRequested(
    ExportCsvRequested event,
    Emitter<ExportState> emit,
  ) async {
    emit(
      state.copyWith(
        status: ExportStatus.authenticating,
        clearResult: true,
        clearError: true,
      ),
    );

    final authResult = await _biometricService.authenticateOwner();
    if (!authResult.authenticated) {
      emit(
        state.copyWith(
          status: ExportStatus.failure,
          errorMessage:
              authResult.errorMessage ?? 'Biometric authentication required.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: ExportStatus.exporting, clearError: true));

    try {
      final entries = await _databaseService.getFeedbackEntriesByOwner(
        event.owner.uid,
      );
      if (entries.isEmpty) {
        emit(
          state.copyWith(
            status: ExportStatus.empty,
            errorMessage: 'No feedback entries collected yet to export.',
          ),
        );
        return;
      }

      final exportResult = await _csvExportService.exportFeedbackToDownloads(
        entries,
      );
      emit(
        state.copyWith(
          status: ExportStatus.success,
          result: exportResult,
          clearError: true,
        ),
      );
    } on ScopedStorageException catch (e) {
      emit(
        state.copyWith(
          status: ExportStatus.failure,
          errorMessage: e.message,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ExportStatus.failure,
          errorMessage: 'Failed to generate or save CSV: $e',
        ),
      );
    }
  }

  void _onExportReset(ExportReset event, Emitter<ExportState> emit) {
    emit(const ExportState());
  }
}
