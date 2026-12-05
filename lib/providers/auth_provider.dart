import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../models/models.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.api) {
    api.onUnauthorized = _forceLogout;
  }

  final ApiClient api;

  /// Dipanggil setelah login berhasil / sesi tersimpan dipulihkan.
  Future<void> Function()? onLoggedIn;

  /// Dipanggil sebelum logout (token API masih berlaku).
  Future<void> Function()? onBeforeLogout;

  AppUser? user;
  bool ready = false;

  static const _kToken = 'token';
  static const _kUser = 'user';

  bool get isLoggedIn => user != null && api.token != null;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_kToken);
      final cached = prefs.getString(_kUser);
      if (token != null && cached != null) {
        api.token = token;
        user = AppUser.fromJson(jsonDecode(cached) as Map<String, dynamic>);
        ready = true;
        notifyListeners();
        onLoggedIn?.call();
        // Segarkan profil di latar belakang; 401 akan memicu logout otomatis.
        try {
          await refreshProfile();
        } catch (_) {}
        return;
      }
    } catch (_) {}
    ready = true;
    notifyListeners();
  }

  Future<void> _persist(Map<String, dynamic> userJson) async {
    final prefs = await SharedPreferences.getInstance();
    if (api.token != null) await prefs.setString(_kToken, api.token!);
    await prefs.setString(_kUser, jsonEncode(userJson));
  }

  Future<void> _clearPersisted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }

  Future<void> login(String email, String password) async {
    final res = await api.post('/auth/login', body: {'email': email, 'password': password});
    final data = res['data'] as Map<String, dynamic>;
    api.token = data['token'] as String;
    final userJson = data['user'] as Map<String, dynamic>;
    user = AppUser.fromJson(userJson);
    await _persist(userJson);
    notifyListeners();
    onLoggedIn?.call();
  }

  Future<void> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String confirmation,
  }) async {
    await api.post('/auth/register', body: {
      'name': name,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'password_confirmation': confirmation,
    });
  }

  Future<void> refreshProfile() async {
    final res = await api.get('/profile');
    final userJson = res['data'] as Map<String, dynamic>;
    user = AppUser.fromJson(userJson);
    await _persist(userJson);
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    String? phone,
    String? photoPath,
    String? currentPassword,
    String? newPassword,
  }) async {
    // Memakai POST + _method=PUT agar bisa mengirim berkas foto.
    final res = await api.multipart(
      '/profile',
      fields: {
        '_method': 'PUT',
        'name': name,
        'email': email,
        'phone': phone ?? '',
        if (newPassword != null && newPassword.isNotEmpty) ...{
          'password': newPassword,
          'current_password': currentPassword ?? '',
        },
      },
      files: {if (photoPath != null) 'photo': photoPath},
    );
    final userJson = res['data'] as Map<String, dynamic>;
    user = AppUser.fromJson(userJson);
    await _persist(userJson);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await onBeforeLogout?.call();
      await api.get('/auth/logout');
    } catch (_) {
      // Token lokal tetap dibuang walau server tidak terjangkau.
    }
    await _forceLogout();
  }

  Future<void> _forceLogout() async {
    api.token = null;
    user = null;
    await _clearPersisted();
    notifyListeners();
  }
}
