// Mengelola status autentikasi pengguna (proses masuk, keluar,
// serta penyimpanan status sesi login secara reaktif menggunakan Provider).

import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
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

  /// Membuat salt acak kriptografis (16 byte dalam format hex)
  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Menghasilkan hash SHA-256 yang digabungkan dengan salt
  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    final digest = sha256.convert(bytes);
    return '$salt:${digest.toString()}';
  }

  /// Memverifikasi kata sandi input terhadap hash tersimpan
  bool _verifyPassword(String password, String storedHash) {
    final parts = storedHash.split(':');
    if (parts.length != 2) return false;
    final salt = parts[0];
    final recalculatedHash = _hashPassword(password, salt);
    return recalculatedHash == storedHash;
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

  /// Registrasi akun baru dengan hashing SHA-256 + Salt (tanpa auto-login)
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

      // Hash password menggunakan SHA-256 + random salt
      final String salt = _generateSalt();
      final String hashedPassword = _hashPassword(password, salt);

      final newUser = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'fullName': fullName.trim(),
        'email': normalizedEmail,
        'passwordHash': hashedPassword,
        'createdAt': DateTime.now().toIso8601String(),
      };

      users.add(newUser);
      await prefs.setString(_usersKey, jsonEncode(users));

      _isLoading = false;
      notifyListeners();
      return null; // null menandakan sukses (pengguna harus login manual)
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Terjadi kesalahan saat membuat akun: $e';
    }
  }

  /// Login dan verifikasi kata sandi
  /// Login dan verifikasi kata sandi dengan pesan error spesifik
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
        return 'Email belum terdaftar. Silakan daftar terlebih dahulu.';
      }

      final List<dynamic> users = jsonDecode(usersString);
      final normalizedEmail = email.trim().toLowerCase();

      final user = users.firstWhere(
        (u) => u['email'] == normalizedEmail,
        orElse: () => null,
      );

      // 1. Cek jika email tidak ditemukan
      if (user == null) {
        _isLoading = false;
        notifyListeners();
        return 'Email tidak ditemukan atau belum terdaftar.';
      }

      // 2. Cek jika email ada, tetapi kata sandi salah
      final bool isPasswordValid = _verifyPassword(
        password,
        user['passwordHash'],
      );

      if (!isPasswordValid) {
        _isLoading = false;
        notifyListeners();
        return 'Kata sandi yang Anda masukkan salah.';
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