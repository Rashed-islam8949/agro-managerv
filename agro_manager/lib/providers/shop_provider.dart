import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/database/db_helper.dart';
import '../data/models/shop_profile.dart';

class ShopProvider extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper();
  ShopProfile? _profile;
  bool _isInitialized = false;
  bool _isLoading = true;

  ShopProfile? get profile => _profile;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;

  Future<void> checkInitialization() async {
    _isLoading = true;
    notifyListeners();

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('shop_profile', limit: 1);

    if (maps.isNotEmpty) {
      _profile = ShopProfile.fromMap(maps.first);
      _isInitialized = true;
    } else {
      _profile = null;
      _isInitialized = false;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> saveProfile(ShopProfile newProfile) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      if (_profile == null) {
        // First time setup insert
        final id = await db.insert('shop_profile', newProfile.toMap());
        _profile = newProfile.copyWith(id: id);
        _isInitialized = true;
      } else {
        // Update profile
        await db.update(
          'shop_profile',
          newProfile.toMap(),
          where: 'id = ?',
          whereArgs: [_profile!.id],
        );
        _profile = newProfile;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> resetProfile() async {
    final db = await _dbHelper.database;
    await db.delete('shop_profile');
    _profile = null;
    _isInitialized = false;
    notifyListeners();
  }
}
