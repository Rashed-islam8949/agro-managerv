import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../core/database/db_helper.dart';
import '../data/models/security_config.dart';

class SecurityProvider extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper();
  final LocalAuthentication _auth = LocalAuthentication();
  
  SecurityConfig _config = SecurityConfig();
  bool _isAppLocked = false;
  bool _isLoading = false;

  SecurityConfig get config => _config;
  bool get isAppLocked => _isAppLocked;
  bool get isLoading => _isLoading;

  bool get isPinSetup => _config.pin != null && _config.pin!.isNotEmpty;

  Future<void> loadSecurityConfig() async {
    _isLoading = true;
    notifyListeners();

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('security_config', limit: 1);

    if (maps.isNotEmpty) {
      _config = SecurityConfig.fromMap(maps.first);
      // Lock app on launch if PIN is configured
      if (isPinSetup) {
        _isAppLocked = true;
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> setPin(String? pin) async {
    final db = await _dbHelper.database;
    try {
      await db.update(
        'security_config',
        {'pin': pin},
        where: 'id = 1',
      );
      _config = SecurityConfig(pin: pin, fingerprintEnabled: _config.fingerprintEnabled);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> toggleBiometric(bool enabled) async {
    final db = await _dbHelper.database;
    try {
      final isAvailable = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!isAvailable && enabled) {
        return false; // Hardware not supported
      }

      await db.update(
        'security_config',
        {'fingerprint_enabled': enabled ? 1 : 0},
        where: 'id = 1',
      );
      _config = SecurityConfig(pin: _config.pin, fingerprintEnabled: enabled);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  bool verifyPin(String pin) {
    if (_config.pin == pin) {
      _isAppLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> verifyBiometric() async {
    try {
      final isAvailable = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!isAvailable) return false;

      final didAuthenticate = await _auth.authenticate(
        localizedReason: 'Please authenticate to unlock Agro Manager',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (didAuthenticate) {
        _isAppLocked = false;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  void lockApp() {
    if (isPinSetup) {
      _isAppLocked = true;
      notifyListeners();
    }
  }
}
