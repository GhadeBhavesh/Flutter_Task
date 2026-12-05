import 'package:equatable/equatable.dart';

enum FeedbackMediaType { image, video }

/// Represents an attached screenshot, photo, or video stored in Scoped Storage.
class FeedbackMediaItem extends Equatable {
  const FeedbackMediaItem({
    required this.id,
    required this.fileName,
    required this.mediaType,
    required this.localPath,
    required this.scopedUri,
    required this.displayPath,
    this.sizeBytes,
  });

  final String id;
  final String fileName;
  final FeedbackMediaType mediaType;
  final String localPath;
  final String scopedUri;
  final String displayPath;
  final int? sizeBytes;

  bool get isVideo => mediaType == FeedbackMediaType.video;

  String get exportLink =>
      scopedUri.isNotEmpty ? '$displayPath [$scopedUri]' : localPath;

  Map<String, Object?> toMap({required int feedbackId}) {
    return <String, Object?>{
      'feedback_id': feedbackId,
      'file_name': fileName,
      'media_type': mediaType.name,
      'local_path': localPath,
      'scoped_uri': scopedUri,
      'display_path': displayPath,
      'size_bytes': sizeBytes,
      'created_at': DateTime.now().toIso8601String(),
    };
  }

  factory FeedbackMediaItem.fromMap(Map<String, Object?> map) {
    final typeName = (map['media_type'] as String?) ?? 'image';
    return FeedbackMediaItem(
      id: '${map['id'] ?? ''}',
      fileName: (map['file_name'] as String?) ?? 'attachment',
      mediaType: typeName == 'video'
          ? FeedbackMediaType.video
          : FeedbackMediaType.image,
      localPath: (map['local_path'] as String?) ?? '',
      scopedUri: (map['scoped_uri'] as String?) ?? '',
      displayPath: (map['display_path'] as String?) ?? '',
      sizeBytes: map['size_bytes'] as int?,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    fileName,
    mediaType,
    localPath,
    scopedUri,
    displayPath,
    sizeBytes,
  ];
}
