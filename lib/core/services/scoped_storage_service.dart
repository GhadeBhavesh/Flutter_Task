import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ScopedStorageException implements Exception {
  const ScopedStorageException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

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

/// Saves media attachments and exported CSVs into Scoped Storage
/// (the public Downloads directory via Android MediaStore).
abstract class ScopedStorageService {
  Future<bool> requestStoragePermission();

  Future<ScopedStorageSaveResult> saveBytesToDownloads({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String subFolder,
    bool showNotification = true,
  });

  Future<ScopedStorageSaveResult> saveFileToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    required String subFolder,
    bool showNotification = false,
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
  Future<bool> requestStoragePermission() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final granted = await _channel.invokeMethod<bool>(
          'requestStoragePermission',
        );
        return granted ?? false;
      } on PlatformException catch (e) {
        throw ScopedStorageException(
          e.code,
          e.message ?? 'Unable to request storage permission.',
        );
      }
    }
    return true;
  }

  @override
  Future<ScopedStorageSaveResult> saveBytesToDownloads({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String subFolder,
    bool showNotification = true,
  }) async {
    if (!kIsWeb && Platform.isAndroid) {
      final granted = await requestStoragePermission();
      if (!granted) {
        throw const ScopedStorageException(
          'PERMISSION_DENIED',
          'Storage permission is required to save the report to Downloads.',
        );
      }
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'saveBytesToDownloads',
          <String, dynamic>{
            'bytes': bytes,
            'fileName': fileName,
            'mimeType': mimeType,
            'subFolder': subFolder,
            'showNotification': showNotification,
          },
        );
        return _parseChannelResult(
          raw,
          fileName: fileName,
          subFolder: subFolder,
        );
      } on PlatformException catch (e) {
        throw ScopedStorageException(
          e.code,
          e.message ?? 'Could not save file to Downloads.',
        );
      }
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
    bool showNotification = false,
  }) async {
    if (!kIsWeb && Platform.isAndroid) {
      final granted = await requestStoragePermission();
      if (!granted) {
        throw const ScopedStorageException(
          'PERMISSION_DENIED',
          'Storage permission is required to save media to Downloads.',
        );
      }
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'saveFileToDownloads',
          <String, dynamic>{
            'sourcePath': sourcePath,
            'fileName': fileName,
            'mimeType': mimeType,
            'subFolder': subFolder,
            'showNotification': showNotification,
          },
        );
        return _parseChannelResult(
          raw,
          fileName: fileName,
          subFolder: subFolder,
        );
      } on PlatformException catch (e) {
        throw ScopedStorageException(
          e.code,
          e.message ?? 'Could not save media to Downloads.',
        );
      }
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
      try {
        final opened = await _channel.invokeMethod<bool>(
          'openUri',
          <String, dynamic>{'uri': uri, 'mimeType': mimeType},
        );
        return opened ?? false;
      } on PlatformException {
        return false;
      }
    }
    return false;
  }

  ScopedStorageSaveResult _parseChannelResult(
    Map<String, dynamic>? raw, {
    required String fileName,
    required String subFolder,
  }) {
    if (raw == null) {
      throw const ScopedStorageException(
        'NULL_RESULT',
        'MediaStore returned an empty response.',
      );
    }
    final prefix = subFolder.isEmpty ? 'Download' : 'Download/$subFolder';
    return ScopedStorageSaveResult(
      uri: (raw['uri'] as String?) ?? '',
      displayPath: (raw['displayPath'] as String?) ?? '$prefix/$fileName',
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
    final targetDir = subFolder.isEmpty
        ? baseDir
        : Directory(p.join(baseDir.path, subFolder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    return File(p.join(targetDir.path, fileName));
  }
}
