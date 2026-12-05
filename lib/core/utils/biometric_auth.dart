import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import 'biometric_auth_stub.dart'
    if (dart.library.js_interop) 'biometric_auth_web.dart' as web_biometric;

class BiometricAuthResult {
  const BiometricAuthResult({
    required this.authenticated,
    this.errorMessage,
  });

  final bool authenticated;
  final String? errorMessage;
}

class BiometricAuth {
  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> hasFaceBiometric() async {
    if (kIsWeb) {
      return web_biometric.hasWebFaceBiometric();
    }
    try {
      final available = await _auth.getAvailableBiometrics();
      return available.contains(BiometricType.face);
    } catch (_) {
      return false;
    }
  }

  static Future<BiometricAuthResult> authenticate({
    required String reason,
    bool isRegistration = false,
    String? userEmail,
  }) async {
    if (kIsWeb) {
      final result = await web_biometric.authenticateWeb(
        isRegistration: isRegistration,
        userEmail: userEmail,
      );
      return BiometricAuthResult(
        authenticated: result.authenticated,
        errorMessage: result.errorMessage,
      );
    }

    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!isSupported && !canCheck) {
        return const BiometricAuthResult(
          authenticated: false,
          errorMessage: 'Perangkat ini tidak mendukung Face ID / Sidik Jari.',
        );
      }

      final success = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      return BiometricAuthResult(
        authenticated: success,
        errorMessage: success ? null : 'Verifikasi biometrik gagal. Coba lagi.',
      );
    } on LocalAuthException catch (e) {
      return BiometricAuthResult(
        authenticated: false,
        errorMessage: _friendlyError(e.code),
      );
    } catch (_) {
      return const BiometricAuthResult(
        authenticated: false,
        errorMessage: 'Gagal membuka verifikasi biometrik perangkat.',
      );
    }
  }

  static String? _friendlyError(LocalAuthExceptionCode code) {
    return switch (code) {
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled ||
      LocalAuthExceptionCode.userRequestedFallback =>
        null,
      LocalAuthExceptionCode.noBiometricsEnrolled =>
        'Face ID / Sidik Jari belum diatur di pengaturan perangkat.',
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
        'Sensor biometrik tidak tersedia di perangkat ini.',
      LocalAuthExceptionCode.noCredentialsSet =>
        'Kunci layar perangkat belum diatur.',
      LocalAuthExceptionCode.temporaryLockout ||
      LocalAuthExceptionCode.biometricLockout =>
        'Terlalu banyak percobaan gagal. Coba lagi nanti atau buka kunci perangkat.',
      _ => 'Verifikasi biometrik gagal. Coba lagi.',
    };
  }
}
