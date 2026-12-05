import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:task/core/models/feedback_media_item.dart';
import 'package:task/core/services/scoped_storage_service.dart';
import 'package:uuid/uuid.dart';

/// Handles picking/capturing screenshots, photos, and videos and persisting them
/// into Android Scoped Storage (Downloads/PulseFeedback/Media).
abstract class MediaPickerService {
  Future<List<FeedbackMediaItem>> pickImagesFromGallery();

  Future<FeedbackMediaItem?> capturePhoto();

  Future<FeedbackMediaItem?> pickVideoFromGallery();

  Future<FeedbackMediaItem?> recordVideo();
}

class DeviceMediaPickerService implements MediaPickerService {
  DeviceMediaPickerService({
    required this._scopedStorageService,
    ImagePicker? picker,
    Uuid? uuid,
  }) : _picker = picker ?? ImagePicker(),
       _uuid = uuid ?? const Uuid();

  final ScopedStorageService _scopedStorageService;
  final ImagePicker _picker;
  final Uuid _uuid;

  static const String mediaSubFolder = 'PulseFeedback/Media';

  @override
  Future<List<FeedbackMediaItem>> pickImagesFromGallery() async {
    final files = await _picker.pickMultiImage(imageQuality: 90);
    if (files.isEmpty) {
      return const <FeedbackMediaItem>[];
    }

    final results = <FeedbackMediaItem>[];
    for (final file in files) {
      results.add(
        await _persistPickedMedia(file, mediaType: FeedbackMediaType.image),
      );
    }
    return results;
  }

  @override
  Future<FeedbackMediaItem?> capturePhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
    );
    if (file == null) {
      return null;
    }
    return _persistPickedMedia(file, mediaType: FeedbackMediaType.image);
  }

  @override
  Future<FeedbackMediaItem?> pickVideoFromGallery() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) {
      return null;
    }
    return _persistPickedMedia(file, mediaType: FeedbackMediaType.video);
  }

  @override
  Future<FeedbackMediaItem?> recordVideo() async {
    final file = await _picker.pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(minutes: 2),
    );
    if (file == null) {
      return null;
    }
    return _persistPickedMedia(file, mediaType: FeedbackMediaType.video);
  }

  Future<FeedbackMediaItem> _persistPickedMedia(
    XFile pickedFile, {
    required FeedbackMediaType mediaType,
  }) async {
    final id = _uuid.v4().substring(0, 8);
    final rawExt = p.extension(pickedFile.path).toLowerCase();
    final ext = rawExt.isNotEmpty
        ? rawExt
        : (mediaType == FeedbackMediaType.video ? '.mp4' : '.jpg');
    final prefix = mediaType == FeedbackMediaType.video ? 'VID' : 'IMG';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = '${prefix}_${timestamp}_$id$ext';
    final mimeType = _resolveMimeType(ext, mediaType);

    // Copy to an app-private cache location so previews stay readable across screens.
    final cacheDir = await getApplicationSupportDirectory();
    final localMediaDir = Directory(p.join(cacheDir.path, 'media_cache'));
    if (!await localMediaDir.exists()) {
      await localMediaDir.create(recursive: true);
    }
    final localCopy = File(p.join(localMediaDir.path, fileName));
    await File(pickedFile.path).copy(localCopy.path);
    final sizeBytes = await localCopy.length();

    // Also persist to public Downloads folder via Scoped Storage / MediaStore.
    final scopedResult = await _scopedStorageService.saveFileToDownloads(
      sourcePath: localCopy.path,
      fileName: fileName,
      mimeType: mimeType,
      subFolder: mediaSubFolder,
    );

    return FeedbackMediaItem(
      id: id,
      fileName: fileName,
      mediaType: mediaType,
      localPath: localCopy.path,
      scopedUri: scopedResult.uri,
      displayPath: scopedResult.displayPath,
      sizeBytes: sizeBytes,
    );
  }

  String _resolveMimeType(String ext, FeedbackMediaType type) {
    if (type == FeedbackMediaType.video) {
      switch (ext) {
        case '.mov':
          return 'video/quicktime';
        case '.webm':
          return 'video/webm';
        default:
          return 'video/mp4';
      }
    }
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }
}
