import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/local_storage_service.dart';
import '../widgets/guest_login_dialog.dart';

class AuthProvider with ChangeNotifier {
  static const String _usersKey = 'kopi_nusantara_users';
  static const String _currentUserKey = 'kopi_nusantara_current_user';
  static const String _isGuestKey = 'kopi_nusantara_is_guest';

  final LocalStorageService _localStorage = LocalStorageService();

  Map<String, dynamic>? _currentUser;

  bool _isGuest = false;
  bool _isLoading = true;

  // Getter data pengguna
  Map<String, dynamic>? get currentUser => _currentUser;

  bool get isAuthenticated => !_isLoading && _currentUser != null && !_isGuest;

  bool get isGuest => _isGuest;

  bool get isLoading => _isLoading;

  String? get userName => _currentUser?['fullName'] as String?;

  String? get userEmail => _currentUser?['email'] as String?;

  String? get userUsername => _currentUser?['username'] as String?;

  String? get userBio => _currentUser?['bio'] as String?;

  String? get userPhotoPath => _currentUser?['photoPath'] as String?;

  AuthProvider() {
    initialize();
  }

  /// Memastikan pengguna sudah login. Jika Guest / belum login,
  /// otomatis menampilkan GuestLoginDialog dan mengembalikan `false`.
  Future<bool> requireAuthenticated(
      BuildContext context, {
        String? coffeeName,
        String? imageAsset,
        String? message,
      }) async {
    if (_isLoading) {
      await _loadSession();
    }

    final validSession =
        !_isGuest && _currentUser != null && (userEmail ?? '').trim().isNotEmpty;

    if (validSession) {
      return true;
    }

    if (context.mounted) {
      await GuestLoginDialog.show(
        context,
        coffeeName: coffeeName,
        imageAsset: imageAsset,
        message: message ??
            'Masuk atau daftar akun terlebih dahulu untuk memberi rating, komentar, suka, atau balasan.',
      );
    }

    return false;
  }

  // Inisialisasi aplikasi
  Future<void> initialize() async {
    try {
      await seedDefaultUser();
      await _loadSession();
    } catch (e) {
      debugPrint('Gagal memuat sesi: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Membuat salt password
  String _generateSalt() {
    final random = Random.secure();

    final bytes = List<int>.generate(
      16,
          (_) => random.nextInt(256),
    );

    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  // Hash password
  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    final digest = sha256.convert(bytes);

    return '$salt:${digest.toString()}';
  }

  // Memeriksa password
  bool _verifyPassword(String password, String storedHash) {
    final parts = storedHash.split(':');

    if (parts.length != 2) return false;

    final salt = parts[0];
    final recalculatedHash = _hashPassword(password, salt);

    return recalculatedHash == storedHash;
  }

  // Membuat akun default
  Future<void> seedDefaultUser() async {
    final prefs = await SharedPreferences.getInstance();

    final usersString = prefs.getString(_usersKey);

    List<dynamic> users = [];

    if (usersString != null) {
      users = jsonDecode(usersString);
    }

    const defaultEmail = 'kopinusantara@gmail.com';

    final exists = users.any(
          (user) =>
      (user['email'] ?? '').toString().trim().toLowerCase() ==
          defaultEmail,
    );

    if (!exists) {
      const defaultPassword = 'password123';

      final salt = _generateSalt();
      final hashedPassword = _hashPassword(defaultPassword, salt);

      users.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'fullName': 'Penikmat Kopi',
        'username': 'penikmat_kopi',
        'bio': 'Pecinta kopi Nusantara ☕',
        'photoPath': '',
        'email': defaultEmail,
        'passwordHash': hashedPassword,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await prefs.setString(_usersKey, jsonEncode(users));
    }
  }

  // Mengambil sesi login
  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();

    _isGuest = prefs.getBool(_isGuestKey) ?? false;

    final userJson = prefs.getString(_currentUserKey);

    if (userJson != null && !_isGuest) {
      _currentUser = Map<String, dynamic>.from(
        jsonDecode(userJson) as Map,
      );

      final emailStr = (_currentUser!['email'] ?? '').toString().trim();
      if (emailStr.isEmpty) {
        _currentUser = null;
        await _localStorage.saveAuthSession(
          isLoggedIn: false,
          isGuest: _isGuest,
          userName: null,
          userEmail: null,
        );
        return;
      }

      // Melengkapi data akun lama
      _currentUser!['username'] ??= emailStr.split('@').first;
      _currentUser!['bio'] ??= '';
      _currentUser!['photoPath'] ??= '';

      await _localStorage.saveAuthSession(
        isLoggedIn: true,
        isGuest: false,
        userName: _currentUser!['fullName']?.toString(),
        userEmail: emailStr,
      );
    } else {
      _currentUser = null;
      await _localStorage.saveAuthSession(
        isLoggedIn: false,
        isGuest: _isGuest,
        userName: null,
        userEmail: null,
      );
    }
  }

  // Registrasi akun
  Future<String?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();

      final usersString = prefs.getString(_usersKey);

      List<dynamic> users =
      usersString != null ? jsonDecode(usersString) : [];

      final normalizedEmail = email.trim().toLowerCase();

      final exists = users.any(
            (user) =>
        (user['email'] ?? '').toString().trim().toLowerCase() ==
            normalizedEmail,
      );

      if (exists) {
        return 'Email sudah terdaftar. Silakan masuk.';
      }

      final username = normalizedEmail.split('@').first;

      final salt = _generateSalt();
      final hashedPassword = _hashPassword(password, salt);

      final newUser = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'fullName': fullName.trim(),
        'username': username,
        'bio': '',
        'photoPath': '',
        'email': normalizedEmail,
        'passwordHash': hashedPassword,
        'createdAt': DateTime.now().toIso8601String(),
      };

      users.add(newUser);

      await prefs.setString(_usersKey, jsonEncode(users));

      return null;
    } catch (e) {
      return 'Terjadi kesalahan saat membuat akun: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Login akun
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();

      final usersString = prefs.getString(_usersKey);

      if (usersString == null) {
        return 'Email belum terdaftar. Silakan daftar terlebih dahulu.';
      }

      final List<dynamic> users = jsonDecode(usersString);

      final normalizedEmail = email.trim().toLowerCase();

      final matchingUsers = users.where(
            (user) =>
        (user['email'] ?? '').toString().trim().toLowerCase() ==
            normalizedEmail,
      );

      if (matchingUsers.isEmpty) {
        return 'Email tidak ditemukan atau belum terdaftar.';
      }

      final user = matchingUsers.first;

      final passwordHash = user['passwordHash'];

      if (passwordHash == null ||
          !_verifyPassword(password, passwordHash.toString())) {
        return 'Kata sandi yang Anda masukkan salah.';
      }

      final sessionData = {
        'id': user['id'],
        'fullName': user['fullName'],
        'username': user['username'] ??
            user['email'].toString().split('@').first,
        'bio': user['bio'] ?? '',
        'photoPath': user['photoPath'] ?? '',
        'email': user['email'],
      };

      _currentUser = sessionData;
      _isGuest = false;

      await prefs.setBool(_isGuestKey, false);

      await prefs.setString(
        _currentUserKey,
        jsonEncode(sessionData),
      );

      await _localStorage.saveAuthSession(
        isLoggedIn: true,
        isGuest: false,
        userName: sessionData['fullName']?.toString(),
        userEmail: sessionData['email']?.toString(),
      );

      return null;
    } catch (e) {
      return 'Gagal memverifikasi akun: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Login sebagai tamu
  Future<void> loginAsGuest() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove(_currentUserKey);
      await prefs.setBool(_isGuestKey, true);

      _currentUser = null;
      _isGuest = true;

      await _localStorage.saveAuthSession(
        isLoggedIn: false,
        isGuest: true,
        userName: null,
        userEmail: null,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Memperbarui profil pengguna
  Future<String?> updateProfile({
    required String fullName,
    required String username,
    required String bio,
    required String photoPath,
  }) async {
    try {
      if (_currentUser == null || _isGuest) {
        return 'Silakan login terlebih dahulu.';
      }

      if (fullName.trim().isEmpty) {
        return 'Nama lengkap tidak boleh kosong.';
      }

      if (username.trim().isEmpty) {
        return 'Username tidak boleh kosong.';
      }

      final prefs = await SharedPreferences.getInstance();

      final usersString = prefs.getString(_usersKey);

      if (usersString == null) {
        return 'Data akun tidak ditemukan.';
      }

      final List<dynamic> users = jsonDecode(usersString);

      final userId = _currentUser!['id'];

      final index = users.indexWhere(
            (user) => user['id'].toString() == userId.toString(),
      );

      if (index == -1) {
        return 'Akun tidak ditemukan.';
      }

      final normalizedUsername =
      username.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();

      // Memeriksa apakah username sudah digunakan akun lain
      final usernameExists = users.any((user) {
        if (user['id'].toString() == userId.toString()) return false;
        final otherUsername = (user['username'] ?? '')
            .toString()
            .trim()
            .replaceFirst(RegExp(r'^@'), '')
            .toLowerCase();
        return otherUsername == normalizedUsername;
      });

      if (usernameExists) {
        return 'Username sudah digunakan. Silakan pilih username lain.';
      }

      final trimmedPhoto = photoPath.trim().isNotEmpty
          ? photoPath.trim()
          : (_currentUser!['photoPath'] ?? '').toString();

      // Memperbarui data akun
      users[index]['fullName'] = fullName.trim();
      users[index]['username'] = normalizedUsername;
      users[index]['bio'] = bio.trim();
      users[index]['photoPath'] = trimmedPhoto;

      await prefs.setString(_usersKey, jsonEncode(users));

      // Memperbarui sesi pengguna
      _currentUser = {
        ..._currentUser!,
        'fullName': fullName.trim(),
        'username': normalizedUsername,
        'bio': bio.trim(),
        'photoPath': trimmedPhoto,
      };

      await prefs.setString(
        _currentUserKey,
        jsonEncode(_currentUser),
      );

      await _localStorage.saveAuthSession(
        isLoggedIn: true,
        isGuest: false,
        userName: _currentUser!['fullName']?.toString(),
        userEmail: _currentUser!['email']?.toString(),
      );

      notifyListeners();

      return null;
    } catch (e) {
      return 'Gagal memperbarui profil: $e';
    }
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_currentUserKey);
    await prefs.setBool(_isGuestKey, false);

    _currentUser = null;
    _isGuest = false;

    await _localStorage.clearAuthSession();

    notifyListeners();
  }
}