import 'package:equatable/equatable.dart';
import 'package:task/core/models/feedback_media_item.dart';

/// Represents a persisted user feedback submission.
class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    this.id,
    required this.ownerUid,
    required this.ownerName,
    required this.ownerEmail,
    required this.userName,
    required this.userEmail,
    required this.userContact,
    required this.bugTitle,
    required this.bugCategory,
    required this.bugSeverity,
    required this.bugDescription,
    required this.userDevice,
    required this.createdAt,
    this.mediaItems = const <FeedbackMediaItem>[],
  });

  final int? id;
  final String ownerUid;
  final String ownerName;
  final String ownerEmail;
  final String userName;
  final String userEmail;
  final String userContact;
  final String bugTitle;
  final String bugCategory;
  final String bugSeverity;
  final String bugDescription;
  final String userDevice;
  final DateTime createdAt;
  final List<FeedbackMediaItem> mediaItems;

  String get formattedDeviceOwner =>
      ownerEmail.isNotEmpty ? '$ownerName ($ownerEmail)' : ownerName;

  String get formattedUserDetails =>
      'Name: $userName | Email: $userEmail | Contact: $userContact';

  String get formattedBugIssue {
    final prefix = '[$bugSeverity - $bugCategory]';
    return bugTitle.trim().isEmpty ? prefix : '$prefix $bugTitle';
  }

  String get formattedDescriptionAndMedia {
    if (mediaItems.isEmpty) {
      return '$bugDescription | Media: None';
    }
    final links = mediaItems.map((m) => m.exportLink).join('; ');
    return '$bugDescription | Media: $links';
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'owner_uid': ownerUid,
      'owner_name': ownerName,
      'owner_email': ownerEmail,
      'user_name': userName,
      'user_email': userEmail,
      'user_contact': userContact,
      'bug_title': bugTitle,
      'bug_category': bugCategory,
      'bug_severity': bugSeverity,
      'bug_description': bugDescription,
      'user_device': userDevice,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory FeedbackEntry.fromMap(
    Map<String, Object?> map, {
    List<FeedbackMediaItem> mediaItems = const <FeedbackMediaItem>[],
  }) {
    return FeedbackEntry(
      id: map['id'] as int?,
      ownerUid: (map['owner_uid'] as String?) ?? '',
      ownerName: (map['owner_name'] as String?) ?? '',
      ownerEmail: (map['owner_email'] as String?) ?? '',
      userName: (map['user_name'] as String?) ?? '',
      userEmail: (map['user_email'] as String?) ?? '',
      userContact: (map['user_contact'] as String?) ?? '',
      bugTitle: (map['bug_title'] as String?) ?? '',
      bugCategory: (map['bug_category'] as String?) ?? 'Bug',
      bugSeverity: (map['bug_severity'] as String?) ?? 'Medium',
      bugDescription: (map['bug_description'] as String?) ?? '',
      userDevice: (map['user_device'] as String?) ?? 'Unknown Device',
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      mediaItems: mediaItems,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    ownerUid,
    ownerName,
    ownerEmail,
    userName,
    userEmail,
    userContact,
    bugTitle,
    bugCategory,
    bugSeverity,
    bugDescription,
    userDevice,
    createdAt,
    mediaItems,
  ];
}
