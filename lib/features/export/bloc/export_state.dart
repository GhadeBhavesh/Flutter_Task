import 'package:equatable/equatable.dart';
import 'package:task/core/services/csv_export_service.dart';

enum ExportStatus { idle, authenticating, exporting, empty, success, failure }

class ExportState extends Equatable {
  const ExportState({
    this.status = ExportStatus.idle,
    this.result,
    this.errorMessage,
  });

  final ExportStatus status;
  final CsvExportResult? result;
  final String? errorMessage;

  ExportState copyWith({
    ExportStatus? status,
    CsvExportResult? result,
    bool clearResult = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExportState(
      status: status ?? this.status,
      result: clearResult ? null : (result ?? this.result),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[status, result, errorMessage];
}
