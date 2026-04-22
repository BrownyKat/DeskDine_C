import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/customer_profile.dart';

abstract class LocalSessionStore {
  Future<CustomerProfile?> readProfile();
  Future<void> saveProfile(CustomerProfile profile);
  Future<void> clearProfile();
}

class SharedPreferencesSessionStore implements LocalSessionStore {
  static const String _sessionKey = 'deskdine_mobile_session';

  @override
  Future<CustomerProfile?> readProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return CustomerProfile.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveProfile(CustomerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = <String, dynamic>{
      'id': profile.id,
      'name': profile.name,
      'email': profile.email,
      'phone': profile.phone,
    };
    await prefs.setString(_sessionKey, jsonEncode(payload));
  }

  @override
  Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
