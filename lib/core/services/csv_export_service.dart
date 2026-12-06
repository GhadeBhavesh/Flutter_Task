import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/services/scoped_storage_service.dart';

class CsvExportResult {
  const CsvExportResult({
    required this.fileName,
    required this.uri,
    required this.displayPath,
    required this.recordCount,
    required this.usedMediaStore,
    required this.csvPreview,
  });

  final String fileName;
  final String uri;
  final String displayPath;
  final int recordCount;
  final bool usedMediaStore;
  final String csvPreview;
}

/// Builds and exports feedback records to a CSV file in Scoped Storage (Downloads).
class CsvExportService {
  CsvExportService({required this._scopedStorageService});

  final ScopedStorageService _scopedStorageService;

  static const String exportsSubFolder = '';

  static const List<String> headers = <String>[
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  String buildCsvContent(List<FeedbackEntry> entries) {
    final buffer = StringBuffer()..writeln(headers.map(escapeCsvCell).join(','));

    for (final entry in entries) {
      final row = <String>[
        entry.formattedDeviceOwner,
        entry.formattedUserDetails,
        entry.formattedBugIssue,
        entry.userDevice,
        entry.formattedDescriptionAndMedia,
      ];
      buffer.writeln(row.map(escapeCsvCell).join(','));
    }

    return buffer.toString();
  }

  @visibleForTesting
  static String escapeCsvCell(String value) {
    final normalized = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    final needsQuotes =
        normalized.contains(',') ||
        normalized.contains('"') ||
        normalized.contains('\r') ||
        normalized.contains('\n');
    if (!needsQuotes) {
      return normalized;
    }
    final escaped = normalized.replaceAll('"', '""');
    return '"$escaped"';
  }

  Future<CsvExportResult> exportFeedbackToDownloads(
    List<FeedbackEntry> entries,
  ) async {
    final csvContent = buildCsvContent(entries);
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'feedback_export_$stamp.csv';
    final bytes = Uint8List.fromList(utf8.encode(csvContent));

    final saved = await _scopedStorageService.saveBytesToDownloads(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'text/csv',
      subFolder: exportsSubFolder,
    );

    return CsvExportResult(
      fileName: fileName,
      uri: saved.uri,
      displayPath: saved.displayPath,
      recordCount: entries.length,
      usedMediaStore: saved.usedMediaStore,
      csvPreview: csvContent,
    );
  }

  Future<bool> openExportedFile(String uri) {
    return _scopedStorageService.openFileUri(uri: uri, mimeType: 'text/csv');
  }
}
