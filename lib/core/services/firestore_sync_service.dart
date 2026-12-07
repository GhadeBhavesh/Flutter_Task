import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_entry.dart';

/// Syncs device owner profiles and feedback entries to Cloud Firestore
/// under `users/{uid}/feedback/{entryId}`.
abstract class FirestoreSyncService {
  Future<void> syncOwnerProfile(DeviceOwner owner);

  Future<void> syncFeedbackEntry(FeedbackEntry entry);
}

class CloudFirestoreSyncService implements FirestoreSyncService {
  CloudFirestoreSyncService({required this.isFirebaseConfigured});

  final bool isFirebaseConfigured;

  bool get _canSync => isFirebaseConfigured && Firebase.apps.isNotEmpty;

  @override
  Future<void> syncOwnerProfile(DeviceOwner owner) async {
    if (!_canSync || owner.isDemo) {
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(owner.uid)
          .set(<String, Object?>{
            'uid': owner.uid,
            'name': owner.name,
            'email': owner.email,
            'photoUrl': owner.photoUrl,
            'lastLoginAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
    } catch (_) {
      // Local SQLite remains authoritative when offline or rules restrict writes.
    }
  }

  @override
  Future<void> syncFeedbackEntry(FeedbackEntry entry) async {
    if (!_canSync || entry.ownerUid == 'demo-device-owner') {
      return;
    }

    try {
      final userDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(entry.ownerUid);

      final docId = entry.id != null
          ? '${entry.id}'
          : '${entry.createdAt.millisecondsSinceEpoch}';

      await userDoc
          .collection('feedback')
          .doc(docId)
          .set(<String, Object?>{
            'id': entry.id,
            'ownerUid': entry.ownerUid,
            'ownerName': entry.ownerName,
            'ownerEmail': entry.ownerEmail,
            'userName': entry.userName,
            'userEmail': entry.userEmail,
            'userContact': entry.userContact,
            'bugTitle': entry.bugTitle,
            'bugCategory': entry.bugCategory,
            'bugSeverity': entry.bugSeverity,
            'bugDescription': entry.bugDescription,
            'userDevice': entry.userDevice,
            'createdAt': entry.createdAt.toIso8601String(),
            'syncedAt': FieldValue.serverTimestamp(),
            'mediaItems': entry.mediaItems
                .map(
                  (m) => <String, Object?>{
                    'id': m.id,
                    'fileName': m.fileName,
                    'mediaType': m.mediaType.name,
                    'displayPath': m.displayPath,
                    'scopedUri': m.scopedUri,
                    'sizeBytes': m.sizeBytes,
                  },
                )
                .toList(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // Local SQLite submission succeeds even if Firestore sync is offline.
    }
  }
}
