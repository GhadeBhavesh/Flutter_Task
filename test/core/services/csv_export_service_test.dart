import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/models/feedback_media_item.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/scoped_storage_service.dart';

class _MockScopedStorageService extends Mock implements ScopedStorageService {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  test('builds CSV with exact required 5 headers and RFC-4180 escaping', () {
    final storage = _MockScopedStorageService();
    final service = CsvExportService(scopedStorageService: storage);

    final entry = FeedbackEntry(
      id: 1,
      ownerUid: 'owner-1',
      ownerName: 'Alice Owner',
      ownerEmail: 'alice@example.com',
      userName: 'Jane, Doe',
      userEmail: 'jane@test.com',
      userContact: '+1 555 0199',
      bugTitle: 'Button "Pay" unresponsive',
      bugCategory: 'UI / UX',
      bugSeverity: 'High',
      bugDescription: 'Tapped twice, nothing happened.\nTried again.',
      userDevice: 'Samsung Galaxy S24 (Android 15, SDK 35)',
      createdAt: DateTime(2026, 12, 5, 11, 0),
      mediaItems: const <FeedbackMediaItem>[
        FeedbackMediaItem(
          id: 'm1',
          fileName: 'shot.png',
          mediaType: FeedbackMediaType.image,
          localPath: '/cache/shot.png',
          scopedUri: 'content://media/external/downloads/42',
          displayPath: 'Download/PulseFeedback/Media/shot.png',
        ),
      ],
    );

    final csv = service.buildCsvContent(<FeedbackEntry>[entry]);
    final lines = csv.trim().split('\n');

    expect(lines, hasLength(2));
    expect(
      lines.first.trim(),
      'Device Owner,User Details,Bug/Issue,User Device,Description and Media Links',
    );
    expect(lines[1], contains('"Name: Jane, Doe | Email: jane@test.com | Contact: +1 555 0199"'));
    expect(lines[1], contains('"[High - UI / UX] Button ""Pay"" unresponsive"'));
    expect(lines[1], contains('Samsung Galaxy S24 (Android 15, SDK 35)'));
    expect(lines[1], contains('content://media/external/downloads/42'));
  });

  test('exports CSV to Downloads subfolder via ScopedStorageService', () async {
    final storage = _MockScopedStorageService();
    when(
      () => storage.saveBytesToDownloads(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
        mimeType: 'text/csv',
        subFolder: CsvExportService.exportsSubFolder,
      ),
    ).thenAnswer(
      (_) async => const ScopedStorageSaveResult(
        uri: 'content://media/external/downloads/99',
        displayPath: 'Download/PulseFeedback/Exports/feedback_export.csv',
        usedMediaStore: true,
      ),
    );

    final service = CsvExportService(scopedStorageService: storage);
    final entry = FeedbackEntry(
      ownerUid: 'owner-1',
      ownerName: 'Alice Owner',
      ownerEmail: 'alice@example.com',
      userName: 'Jane',
      userEmail: 'jane@test.com',
      userContact: '1234567',
      bugTitle: 'Crash on launch',
      bugCategory: 'Crash',
      bugSeverity: 'Critical',
      bugDescription: 'Immediate crash after splash screen.',
      userDevice: 'Pixel 8',
      createdAt: DateTime(2026, 12, 5),
    );

    final result = await service.exportFeedbackToDownloads(<FeedbackEntry>[entry]);

    expect(result.recordCount, 1);
    expect(result.usedMediaStore, isTrue);
    expect(result.uri, 'content://media/external/downloads/99');
  });
}
