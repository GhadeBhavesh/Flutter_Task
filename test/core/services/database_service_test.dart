import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/models/feedback_media_item.dart';
import 'package:task/core/services/database_service.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabaseService databaseService;

  setUp(() async {
    databaseService = AppDatabaseService(
      databaseFactory: databaseFactoryFfi,
      customDbPath: inMemoryDatabasePath,
    );
    await databaseService.initialize();
  });

  tearDown(() async {
    await databaseService.close();
  });

  test('stores and retrieves current device owner', () async {
    const owner = DeviceOwner(
      uid: 'owner-1',
      name: 'Alice Owner',
      email: 'alice@example.com',
    );

    await databaseService.upsertDeviceOwner(owner);
    final loaded = await databaseService.getCurrentOwner();

    expect(loaded, isNotNull);
    expect(loaded!.uid, owner.uid);
    expect(loaded.name, owner.name);
    expect(loaded.email, owner.email);

    await databaseService.clearCurrentOwner();
    expect(await databaseService.getCurrentOwner(), isNull);
  });

  test('inserts feedback entry with media items and queries by owner', () async {
    final entry = FeedbackEntry(
      ownerUid: 'owner-1',
      ownerName: 'Alice Owner',
      ownerEmail: 'alice@example.com',
      userName: 'Bob Tester',
      userEmail: 'bob@test.com',
      userContact: '+1 555 0100',
      bugTitle: 'Search bar overlaps header',
      bugCategory: 'UI / UX',
      bugSeverity: 'High',
      bugDescription: 'On small screens the search bar clips into the app bar.',
      userDevice: 'Google Pixel 8 (Android 14, SDK 34)',
      createdAt: DateTime(2026, 12, 5, 10, 30),
      mediaItems: const <FeedbackMediaItem>[
        FeedbackMediaItem(
          id: 'm1',
          fileName: 'IMG_1.png',
          mediaType: FeedbackMediaType.image,
          localPath: '/tmp/IMG_1.png',
          scopedUri: 'content://media/external/downloads/101',
          displayPath: 'Download/PulseFeedback/Media/IMG_1.png',
          sizeBytes: 2048,
        ),
      ],
    );

    final id = await databaseService.insertFeedbackEntry(entry);
    expect(id, greaterThan(0));

    final count = await databaseService.getFeedbackCountByOwner('owner-1');
    expect(count, 1);

    final entries = await databaseService.getFeedbackEntriesByOwner('owner-1');
    expect(entries, hasLength(1));
    expect(entries.first.userName, 'Bob Tester');
    expect(entries.first.mediaItems, hasLength(1));
    expect(
      entries.first.mediaItems.first.scopedUri,
      'content://media/external/downloads/101',
    );
  });
}
