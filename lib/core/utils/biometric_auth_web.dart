import 'dart:js_interop';

import 'package:shared_preferences/shared_preferences.dart';

const _prefsWebAuthnCredKey = 'duitku_webauthn_cred_id';

@JS('duitkuWebAuthn.isSupported')
external JSPromise<JSBoolean> _jsIsSupported();

@JS('duitkuWebAuthn.isAppleMobile')
external JSBoolean _jsIsAppleMobile();

@JS('duitkuWebAuthn.register')
external JSPromise<JSString> _jsRegister(JSString userId, JSString userEmail);

@JS('duitkuWebAuthn.authenticate')
external JSPromise<JSBoolean> _jsAuthenticate(JSString credentialId);

Future<bool> hasWebFaceBiometric() async {
  try {
    final supported = (await _jsIsSupported().toDart).toDart;
    return supported && _jsIsAppleMobile().toDart;
  } catch (_) {
    return false;
  }
}

Future<({bool authenticated, String? errorMessage})> authenticateWeb({
  required bool isRegistration,
  String? userEmail,
}) async {
  try {
    final supported = (await _jsIsSupported().toDart).toDart;
    if (!supported) {
      return (
        authenticated: false,
        errorMessage:
            'Browser ini belum mendukung Face ID / Sidik Jari. Pastikan akses lewat Safari/Chrome HTTPS.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final savedCredId = prefs.getString(_prefsWebAuthnCredKey);

    // Daftarkan kredensial WebAuthn baru saat aktivasi atau jika belum pernah terdaftar di perangkat ini
    if (isRegistration || savedCredId == null || savedCredId.isEmpty) {
      final email = (userEmail ?? '').trim();
      final userId = email.isNotEmpty
          ? email
          : 'duitku-${DateTime.now().millisecondsSinceEpoch}';
      final credId =
          (await _jsRegister(userId.toJS, email.toJS).toDart).toDart;
      await prefs.setString(_prefsWebAuthnCredKey, credId);
      return (authenticated: true, errorMessage: null);
    }

    final verified =
        (await _jsAuthenticate(savedCredId.toJS).toDart).toDart;
    return (
      authenticated: verified,
      errorMessage: verified ? null : 'Verifikasi biometrik gagal. Coba lagi.',
    );
  } catch (e) {
    final msg = e.toString();
    if (msg.contains('NotAllowedError') || msg.contains('AbortError')) {
      return (authenticated: false, errorMessage: null);
    }
    if (msg.contains('SecurityError')) {
      return (
        authenticated: false,
        errorMessage: 'Face ID di browser hanya aktif di koneksi HTTPS.',
      );
    }
    if (msg.contains('NotSupportedError')) {
      return (
        authenticated: false,
        errorMessage: 'Browser atau perangkat ini belum mendukung Face ID web.',
      );
    }
    return (
      authenticated: false,
      errorMessage: 'Gagal memverifikasi Face ID. Coba lagi.',
    );
  }
}
