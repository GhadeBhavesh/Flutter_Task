import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Captures a human-readable device identifier for the CSV `User Device` column.
abstract class DeviceInfoService {
  Future<String> getDeviceSummary();
}

class PlatformDeviceInfoService implements DeviceInfoService {
  PlatformDeviceInfoService({DeviceInfoPlugin? plugin})
    : _plugin = plugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _plugin;
  String? _cachedSummary;

  @override
  Future<String> getDeviceSummary() async {
    if (_cachedSummary != null) {
      return _cachedSummary!;
    }

    try {
      if (kIsWeb) {
        final web = await _plugin.webBrowserInfo;
        _cachedSummary = '${web.browserName.name} (${web.platform ?? 'Web'})';
        return _cachedSummary!;
      }

      if (Platform.isAndroid) {
        final android = await _plugin.androidInfo;
        final brand = _capitalize(android.manufacturer);
        final model = android.model;
        final release = android.version.release;
        final sdk = android.version.sdkInt;
        _cachedSummary = '$brand $model (Android $release, SDK $sdk)';
        return _cachedSummary!;
      }

      if (Platform.isIOS) {
        final ios = await _plugin.iosInfo;
        _cachedSummary =
            '${ios.name} ${ios.utsname.machine} (iOS ${ios.systemVersion})';
        return _cachedSummary!;
      }

      if (Platform.isWindows) {
        final win = await _plugin.windowsInfo;
        _cachedSummary = 'Windows (${win.computerName})';
        return _cachedSummary!;
      }

      _cachedSummary = Platform.operatingSystem;
      return _cachedSummary!;
    } catch (_) {
      return 'Unknown Device';
    }
  }

  String _capitalize(String value) {
    if (value.isEmpty) {
      return value;
    }
    return value[0].toUpperCase() + value.substring(1);
  }
}
