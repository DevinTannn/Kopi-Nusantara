// Mengelola status autentikasi pengguna (proses masuk, keluar,
// serta penyimpanan status sesi login secara reaktif menggunakan Provider).

import 'dart:convert';
import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider with ChangeNotifier {
  static const String _usersKey = 'kopi_nusantara_users';
  static const String _currentUserKey = 'kopi_nusantara_current_user';

  Map<String, dynamic>? _currentUser;
  bool _isLoading = false;

  Map<String, dynamic>? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _loadSession();
  }

  /// Memuat sesi pengguna yang sedang login saat aplikasi dibuka
  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_currentUserKey);
    if (userJson != null) {
      _currentUser = jsonDecode(userJson);
      notifyListeners();
    }
  }

  /// Registrasi akun baru dengan hashing bcrypt
  Future<String?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersString = prefs.getString(_usersKey);
      List<dynamic> users = usersString != null ? jsonDecode(usersString) : [];

      final normalizedEmail = email.trim().toLowerCase();

      // Cek apakah email sudah terdaftar
      final exists = users.any((u) => u['email'] == normalizedEmail);
      if (exists) {
        _isLoading = false;
        notifyListeners();
        return 'Email sudah terdaftar. Silakan masuk.';
      }

      // Hash password menggunakan bcrypt + salt otomatis
      final String hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

      final newUser = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'fullName': fullName.trim(),
        'email': normalizedEmail,
        'passwordHash': hashedPassword,
        'createdAt': DateTime.now().toIso8601String(),
      };

      users.add(newUser);
      await prefs.setString(_usersKey, jsonEncode(users));

      // Simpan sesi aktif (tanpa menyertakan hash password di memori sesi)
      final sessionData = {
        'id': newUser['id'],
        'fullName': newUser['fullName'],
        'email': newUser['email'],
      };
      _currentUser = sessionData;
      await prefs.setString(_currentUserKey, jsonEncode(sessionData));

      _isLoading = false;
      notifyListeners();
      return null; // null menandakan sukses
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Terjadi kesalahan saat membuat akun.';
    }
  }

  /// Login dan verifikasi kata sandi menggunakan BCrypt.checkpw
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersString = prefs.getString(_usersKey);

      if (usersString == null) {
        _isLoading = false;
        notifyListeners();
        return 'Akun tidak ditemukan. Silakan daftar terlebih dahulu.';
      }

      final List<dynamic> users = jsonDecode(usersString);
      final normalizedEmail = email.trim().toLowerCase();

      final user = users.firstWhere(
        (u) => u['email'] == normalizedEmail,
        orElse: () => null,
      );

      if (user == null) {
        _isLoading = false;
        notifyListeners();
        return 'Email atau kata sandi salah.';
      }

      // Verifikasi password plain-text dengan hash bcrypt tersimpan
      final bool isPasswordValid = BCrypt.checkpw(
        password,
        user['passwordHash'],
      );

      if (!isPasswordValid) {
        _isLoading = false;
        notifyListeners();
        return 'Email atau kata sandi salah.';
      }

      final sessionData = {
        'id': user['id'],
        'fullName': user['fullName'],
        'email': user['email'],
      };
      _currentUser = sessionData;
      await prefs.setString(_currentUserKey, jsonEncode(sessionData));

      _isLoading = false;
      notifyListeners();
      return null; // null menandakan sukses
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Gagal memverifikasi akun.';
    }
  }

  /// Keluar dari sesi
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
    _currentUser = null;
    notifyListeners();
  }
}