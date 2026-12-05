import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAuthResult {
  const BiometricAuthResult({
    required this.authenticated,
    this.errorMessage,
  });

  final bool authenticated;
  final String? errorMessage;
}

/// Service that verifies the device owner via biometrics or device credentials
/// (fingerprint, face, or device PIN/pattern/password) before allowing export.
abstract class BiometricService {
  Future<BiometricAuthResult> authenticateOwner({
    String reason =
        'Authenticate with fingerprint or device password to export feedback CSV',
  });
}

class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  @override
  Future<BiometricAuthResult> authenticateOwner({
    String reason =
        'Authenticate with fingerprint or device password to export feedback CSV',
  }) async {
    if (kIsWeb) {
      return const BiometricAuthResult(
        authenticated: false,
        errorMessage: 'Biometric authentication is not supported on web.',
      );
    }

    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;

      if (!isSupported && !canCheckBiometrics) {
        return const BiometricAuthResult(
          authenticated: false,
          errorMessage:
              'No biometric sensor or device lock screen (PIN/password) is configured on this device.',
        );
      }

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );

      if (!didAuthenticate) {
        return const BiometricAuthResult(
          authenticated: false,
          errorMessage: 'Authentication was cancelled or failed.',
        );
      }

      return const BiometricAuthResult(authenticated: true);
    } on LocalAuthException catch (e) {
      return BiometricAuthResult(
        authenticated: false,
        errorMessage: _mapExceptionMessage(e),
      );
    } catch (e) {
      return BiometricAuthResult(
        authenticated: false,
        errorMessage: 'Authentication error: $e',
      );
    }
  }

  String _mapExceptionMessage(LocalAuthException e) {
    switch (e.code) {
      case LocalAuthExceptionCode.noCredentialsSet:
      case LocalAuthExceptionCode.noBiometricsEnrolled:
        return 'Set up a fingerprint, PIN, or password in device settings to export.';
      case LocalAuthExceptionCode.noBiometricHardware:
        return 'Biometric hardware is unavailable on this device.';
      case LocalAuthExceptionCode.temporaryLockout:
      case LocalAuthExceptionCode.biometricLockout:
        return 'Too many failed attempts. Please unlock with your device password.';
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
      case LocalAuthExceptionCode.timeout:
        return 'Authentication cancelled.';
      default:
        return e.description ?? 'Unable to verify device owner identity.';
    }
  }
}
