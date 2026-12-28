import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

abstract interface class BiometricService {
  /// Whether this phone has a fingerprint or face enrolled.
  Future<bool> isAvailable();

  /// Shows the system prompt. Returns false if it fails or is cancelled.
  Future<bool> authenticate(String reason);
}

class DeviceBiometricService implements BiometricService {
  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // The phone's own PIN is allowed, so a wet finger is not a lock-out.
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } on Object {
      return false;
    }
  }
}

final biometricServiceProvider = Provider<BiometricService>(
  (ref) => DeviceBiometricService(),
);
