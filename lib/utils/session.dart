import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gomate/models/models.dart';

class SessionProvider extends ChangeNotifier {
  final _storage = const FlutterSecureStorage();
  Map<String, dynamic> _session = {};
  bool _isLoaded = false;

  SessionProvider() {
    _loadSession();
  }

  Future<void> ensureLoaded() async {
    if (!_isLoaded) {
      await _loadSession();
    }
  }

  Future<void> _loadSession() async {
    try {
      final sessionData = await _storage.read(key: 'session');
      if (sessionData != null) {
        _session = json.decode(sessionData);
        _isLoaded = true;
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading session: $e');
      }
    }
  }

  Future<void> set(String key, dynamic value) async {
    _session[key] = value;
    try {
      await _storage.write(
        key: 'session',
        value: json.encode(_session),
      );
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error saving session: $e');
      }
    }
  }

  dynamic get(String key) {
    return _session[key];
  }

  bool get isAuthenticated {
    return _session['isAuthenticated'] == true;
  }

  User? currentUser() {
    final userData = _session['user'];
    if (userData == null) return null;

    try {
      Map<String, dynamic> userMap;
      if (userData is String) {
        userMap = json.decode(userData);
      } else {
        userMap = userData as Map<String, dynamic>;
      }

      if (kDebugMode) {
        print(
            "Parsing user from session: ${userMap.containsKey('driver') ? 'has driver' : 'no driver'}, ${userMap.containsKey('passenger') ? 'has passenger' : 'no passenger'}");
      }

      return User.fromJson(userMap);
    } catch (e) {
      if (kDebugMode) {
        print('Error parsing user data: $e');
      }
      return null;
    }
  }

  Future<void> clear() async {
    _session.clear();
    try {
      await _storage.delete(key: 'session');
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error clearing session: $e');
      }
    }
  }

  void remove(String key) {
    _session.remove(key);
    notifyListeners();
  }

  // logout
  void logout() {
    // clear preferences
    clear();
    notifyListeners();
  }
}
