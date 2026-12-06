import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Result returned when storing a file via Android MediaStore / Scoped Storage.
class ScopedStorageSaveResult {
  const ScopedStorageSaveResult({
    required this.uri,
    required this.displayPath,
    required this.usedMediaStore,
  });

  final String uri;
  final String displayPath;
  final bool usedMediaStore;
}

/// Service that saves media attachments and exported CSVs into Scoped Storage
/// (specifically the public Downloads directory via Android MediaStore).
abstract class ScopedStorageService {
  Future<ScopedStorageSaveResult> saveBytesToDownloads({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String subFolder,
  });

  Future<ScopedStorageSaveResult> saveFileToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    required String subFolder,
  });

  Future<bool> openFileUri({
    required String uri,
    required String mimeType,
  });
}

class PlatformScopedStorageService implements ScopedStorageService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.task/scoped_storage',
  );

  @override
  Future<ScopedStorageSaveResult> saveBytesToDownloads({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String subFolder,
  }) async {
    if (!kIsWeb && Platform.isAndroid) {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'saveBytesToDownloads',
        <String, dynamic>{
          'bytes': bytes,
          'fileName': fileName,
          'mimeType': mimeType,
          'subFolder': subFolder,
        },
      );
      return _parseChannelResult(raw, fileName: fileName, subFolder: subFolder);
    }

    final targetFile = await _resolveFallbackFile(
      fileName: fileName,
      subFolder: subFolder,
    );
    await targetFile.writeAsBytes(bytes, flush: true);
    return ScopedStorageSaveResult(
      uri: targetFile.uri.toString(),
      displayPath: targetFile.path,
      usedMediaStore: false,
    );
  }

  @override
  Future<ScopedStorageSaveResult> saveFileToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    required String subFolder,
  }) async {
    if (!kIsWeb && Platform.isAndroid) {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'saveFileToDownloads',
        <String, dynamic>{
          'sourcePath': sourcePath,
          'fileName': fileName,
          'mimeType': mimeType,
          'subFolder': subFolder,
        },
      );
      return _parseChannelResult(raw, fileName: fileName, subFolder: subFolder);
    }

    final targetFile = await _resolveFallbackFile(
      fileName: fileName,
      subFolder: subFolder,
    );
    await File(sourcePath).copy(targetFile.path);
    return ScopedStorageSaveResult(
      uri: targetFile.uri.toString(),
      displayPath: targetFile.path,
      usedMediaStore: false,
    );
  }

  @override
  Future<bool> openFileUri({
    required String uri,
    required String mimeType,
  }) async {
    if (!kIsWeb && Platform.isAndroid) {
      final opened = await _channel.invokeMethod<bool>(
        'openUri',
        <String, dynamic>{'uri': uri, 'mimeType': mimeType},
      );
      return opened ?? false;
    }
    return false;
  }

  ScopedStorageSaveResult _parseChannelResult(
    Map<String, dynamic>? raw, {
    required String fileName,
    required String subFolder,
  }) {
    if (raw == null) {
      throw StateError('MediaStore channel returned null result');
    }
    return ScopedStorageSaveResult(
      uri: (raw['uri'] as String?) ?? '',
      displayPath:
          (raw['displayPath'] as String?) ?? 'Download/$subFolder/$fileName',
      usedMediaStore: (raw['usedMediaStore'] as bool?) ?? true,
    );
  }

  Future<File> _resolveFallbackFile({
    required String fileName,
    required String subFolder,
  }) async {
    final baseDir =
        await getDownloadsDirectory() ??
        await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(baseDir.path, subFolder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    return File(p.join(targetDir.path, fileName));
  }
}
