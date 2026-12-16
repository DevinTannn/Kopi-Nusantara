
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note_model.dart';

class LocalStorageService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyIsGuest = 'is_guest';
  static const String _keyUserName = 'user_name';
  static const String _keyUserEmail = 'user_email';
  static const String _keyRegisteredUsers = 'registered_users';
  static const String _keyFavorites = 'favorite_coffee_ids';
  static const String _keyNotes = 'coffee_notes';
  static const String _keySharedNotes = 'coffee_notes_shared';

  String _normalizeEmail(String? email) {
    return (email ?? '').trim().toLowerCase();
  }

  String _favoritesKeyFor(String normalizedEmail) {
    return '${_keyFavorites}_$normalizedEmail';
  }

  String _notesKeyFor(String normalizedEmail) {
    return '${_keyNotes}_$normalizedEmail';
  }

  Future<String?> _resolveAuthenticatedEmail({
    String? userEmail,
    bool? isGuest,
  }) async {
    final session = await getAuthSession();
    final guestMode = isGuest ?? (session['isGuest'] == true);

    if (guestMode) {
      return null;
    }

    final sessionEmail = _normalizeEmail(
      session['userEmail']?.toString(),
    );

    final requestedEmail = _normalizeEmail(userEmail);

    final effectiveEmail =
    sessionEmail.isNotEmpty ? sessionEmail : requestedEmail;

    if (effectiveEmail.isEmpty) {
      return null;
    }

    if (sessionEmail.isNotEmpty &&
        requestedEmail.isNotEmpty &&
        requestedEmail != sessionEmail) {
      return sessionEmail;
    }

    return effectiveEmail;
  }

  // --- MANAJEMEN AKUN TERDAFTAR ---

  Future<void> saveRegisteredUsers(
      List<Map<String, dynamic>> users,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    final encodedList = users.map((user) => jsonEncode(user)).toList();

    await prefs.setStringList(
      _keyRegisteredUsers,
      encodedList,
    );
  }

  Future<List<Map<String, dynamic>>> getRegisteredUsers() async {
    final prefs = await SharedPreferences.getInstance();

    final rawList = prefs.getStringList(_keyRegisteredUsers) ?? [];

    final List<Map<String, dynamic>> users = [];

    for (final item in rawList) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map) {
          users.add(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        // Lewati item JSON yang rusak
      }
    }

    return users;
  }

  Future<bool> registerUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final users = await getRegisteredUsers();

    final alreadyExists = users.any(
          (user) =>
      _normalizeEmail(user['email']?.toString()) == normalizedEmail,
    );

    if (alreadyExists) {
      return false;
    }

    users.add({
      'name': name.trim(),
      'email': normalizedEmail,
      'password': password,
      'username': '',
      'bio': '',
      'photoPath': '',
    });

    await saveRegisteredUsers(users);

    return true;
  }

  Future<Map<String, dynamic>?> authenticateUser({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final users = await getRegisteredUsers();

    for (final user in users) {
      final storedEmail = _normalizeEmail(user['email']?.toString());
      final storedPassword = (user['password'] ?? '').toString();

      if (storedEmail == normalizedEmail && storedPassword == password) {
        return user;
      }
    }

    return null;
  }

  // --- MEMPERBARUI & MEMBACA PROFIL PENGGUNA ---

  Future<bool> updateUserProfile({
    required String email,
    required String name,
    required String username,
    required String bio,
    String? photoPath,
  }) async {
    final users = await getRegisteredUsers();
    final normalizedEmail = _normalizeEmail(email);

    final index = users.indexWhere(
          (user) =>
      _normalizeEmail(user['email']?.toString()) == normalizedEmail,
    );

    if (index == -1) {
      return false;
    }

    users[index]['name'] = name.trim();
    users[index]['username'] = username.trim();
    users[index]['bio'] = bio.trim();

    if (photoPath != null && photoPath.trim().isNotEmpty) {
      users[index]['photoPath'] = photoPath.trim();
    }

    await saveRegisteredUsers(users);

    final prefs = await SharedPreferences.getInstance();
    final activeEmail = _normalizeEmail(
      prefs.getString(_keyUserEmail),
    );

    if (activeEmail == normalizedEmail) {
      await prefs.setString(_keyUserName, name.trim());
    }

    return true;
  }

  Future<Map<String, dynamic>?> getUserProfile({
    String? userEmail,
  }) async {
    final session = await getAuthSession();

    final targetEmail = _normalizeEmail(
      userEmail?.isNotEmpty == true
          ? userEmail
          : session['userEmail']?.toString(),
    );

    if (targetEmail.isEmpty) return null;

    final users = await getRegisteredUsers();

    for (final user in users) {
      if (_normalizeEmail(user['email']?.toString()) == targetEmail) {
        return Map<String, dynamic>.from(user);
      }
    }

    return null;
  }

  Future<String?> getUserPhotoPath({
    String? userEmail,
  }) async {
    final profile = await getUserProfile(userEmail: userEmail);

    final photoFromUser = (profile?['photoPath'] ??
        profile?['photo_path'] ??
        profile?['avatar'] ??
        '')
        .toString()
        .trim();

    if (photoFromUser.isNotEmpty &&
        photoFromUser.toLowerCase() != 'null') {
      return photoFromUser;
    }

    final prefs = await SharedPreferences.getInstance();

    final email = _normalizeEmail(
      userEmail?.isNotEmpty == true
          ? userEmail
          : prefs.getString(_keyUserEmail),
    );

    final suffix = email.isNotEmpty ? '_$email' : '';

    final keys = [
      'profile_avatar$suffix',
      'user_avatar$suffix',
      'avatar_path$suffix',
      'profile_image$suffix',
      'photo_base64$suffix',
      'profile_avatar',
      'user_avatar',
      'avatar_path',
      'profile_image',
    ];

    for (final key in keys) {
      final val = (prefs.getString(key) ?? '').trim();

      if (val.isNotEmpty && val.toLowerCase() != 'null') {
        return val;
      }
    }

    return null;
  }

  // Menambahkan akun bawaan agar langsung bisa login
  Future<void> seedDefaultUser({
    String name = 'Penikmat Kopi',
    String email = 'kopinusantara@gmail.com',
    String password = 'password123',
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final users = await getRegisteredUsers();

    final exists = users.any(
          (user) =>
      _normalizeEmail(user['email']?.toString()) == normalizedEmail,
    );

    if (!exists) {
      users.add({
        'name': name.trim(),
        'email': normalizedEmail,
        'password': password,
        'username': '',
        'bio': '',
        'photoPath': '',
      });

      await saveRegisteredUsers(users);
    }
  }

  // --- SESI LOGIN AKTIF ---

  Future<void> saveAuthSession({
    required bool isLoggedIn,
    required bool isGuest,
    String? userName,
    String? userEmail,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (isGuest) {
      await prefs.setBool(_keyIsLoggedIn, false);
      await prefs.setBool(_keyIsGuest, true);
      await prefs.remove(_keyUserName);
      await prefs.remove(_keyUserEmail);
      return;
    }

    await prefs.setBool(_keyIsLoggedIn, isLoggedIn);
    await prefs.setBool(_keyIsGuest, false);

    if (isLoggedIn && userName != null && userName.trim().isNotEmpty) {
      await prefs.setString(_keyUserName, userName.trim());
    } else {
      await prefs.remove(_keyUserName);
    }

    final normalizedEmail = _normalizeEmail(userEmail);

    if (isLoggedIn && normalizedEmail.isNotEmpty) {
      await prefs.setString(
        _keyUserEmail,
        normalizedEmail,
      );
    } else {
      await prefs.remove(_keyUserEmail);
    }
  }

  Future<Map<String, dynamic>> getAuthSession() async {
    final prefs = await SharedPreferences.getInstance();

    final isGuest = prefs.getBool(_keyIsGuest) ?? false;
    final rawLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;

    final userEmail = _normalizeEmail(
      prefs.getString(_keyUserEmail),
    );

    final userName = prefs.getString(_keyUserName);

    final isLoggedIn =
        !isGuest && (rawLoggedIn || userEmail.isNotEmpty) &&
            userEmail.isNotEmpty;

    return {
      'isLoggedIn': isLoggedIn,
      'isGuest': isGuest,
      'userName': isLoggedIn ? userName : null,
      'userEmail': isLoggedIn ? userEmail : null,
    };
  }

  Future<void> clearAuthSession() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyIsGuest);
    await prefs.remove(_keyUserName);
    await prefs.remove(_keyUserEmail);
  }

  // --- FAVORIT PER AKUN ---

  Future<void> saveFavorites(
      List<String> coffeeIds, {
        String? userEmail,
        bool? isGuest,
      }) async {
    final effectiveEmail = await _resolveAuthenticatedEmail(
      userEmail: userEmail,
      isGuest: isGuest,
    );

    if (effectiveEmail == null) return;

    final prefs = await SharedPreferences.getInstance();
    final key = _favoritesKeyFor(effectiveEmail);

    final sanitizedIds = coffeeIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    await prefs.setStringList(key, sanitizedIds);
  }

  Future<List<String>> getFavorites({
    String? userEmail,
    bool? isGuest,
  }) async {
    final effectiveEmail = await _resolveAuthenticatedEmail(
      userEmail: userEmail,
      isGuest: isGuest,
    );

    if (effectiveEmail == null) return [];

    final prefs = await SharedPreferences.getInstance();
    final key = _favoritesKeyFor(effectiveEmail);

    if (prefs.containsKey(key)) {
      return prefs.getStringList(key) ?? [];
    }

    // Migrasi satu kali dari kunci lama hanya jika belum ada data milik akun ini
    final legacy = prefs.getStringList(_keyFavorites);

    if (legacy != null && legacy.isNotEmpty) {
      await prefs.setStringList(key, legacy);
      await prefs.remove(_keyFavorites);

      return legacy;
    }

    return [];
  }

  // --- CATATAN RASA KOPI BERSAMA (SEMUA USER) ---

  Future<List<NoteModel>> getSharedNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final rawShared = prefs.getStringList(_keySharedNotes);

    final Map<String, NoteModel> notesById = {};

    void collectFromList(List<String> rawList) {
      for (final item in rawList) {
        try {
          final decoded = jsonDecode(item);

          if (decoded is Map<String, dynamic>) {
            final note = NoteModel.fromMap(decoded);

            if (note.id.isNotEmpty) {
              notesById[note.id] = note;
            }
          } else if (decoded is Map) {
            final note = NoteModel.fromMap(
              Map<String, dynamic>.from(decoded),
            );

            if (note.id.isNotEmpty) {
              notesById[note.id] = note;
            }
          }
        } catch (_) {
          // Lewati item JSON yang rusak
        }
      }
    }

    if (rawShared != null) {
      collectFromList(rawShared);
    }

    final legacy = prefs.getStringList(_keyNotes);

    if (legacy != null && legacy.isNotEmpty) {
      collectFromList(legacy);
    }

    for (final key in prefs.getKeys()) {
      if (key.startsWith('${_keyNotes}_')) {
        final perUserList = prefs.getStringList(key) ?? [];
        collectFromList(perUserList);
      }
    }

    final merged = notesById.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    if (rawShared == null && merged.isNotEmpty) {
      await saveSharedNotes(merged);
    }

    return merged;
  }

  Future<void> saveSharedNotes(List<NoteModel> notes) async {
    final prefs = await SharedPreferences.getInstance();

    final encodedList =
    notes.map((note) => jsonEncode(note.toMap())).toList();

    await prefs.setStringList(_keySharedNotes, encodedList);
  }

  // --- CATATAN RASA KOPI PER AKUN ---

  Future<void> saveNotes(
      List<NoteModel> notes, {
        String? userEmail,
        bool? isGuest,
      }) async {
    final effectiveEmail = await _resolveAuthenticatedEmail(
      userEmail: userEmail,
      isGuest: isGuest,
    );

    if (effectiveEmail == null) return;

    final prefs = await SharedPreferences.getInstance();
    final key = _notesKeyFor(effectiveEmail);

    final encodedList =
    notes.map((note) => jsonEncode(note.toMap())).toList();

    await prefs.setStringList(key, encodedList);
  }

  Future<List<NoteModel>> getNotes({
    String? userEmail,
    bool? isGuest,
  }) async {
    final effectiveEmail = await _resolveAuthenticatedEmail(
      userEmail: userEmail,
      isGuest: isGuest,
    );

    if (effectiveEmail == null) return [];

    final prefs = await SharedPreferences.getInstance();
    final key = _notesKeyFor(effectiveEmail);

    final List<String> rawList;

    if (prefs.containsKey(key)) {
      rawList = prefs.getStringList(key) ?? [];
    } else {
      // Migrasi satu kali catatan lama ke akun aktif jika ada
      final legacyNotes = prefs.getStringList(_keyNotes);

      if (legacyNotes != null && legacyNotes.isNotEmpty) {
        await prefs.setStringList(key, legacyNotes);
        await prefs.remove(_keyNotes);

        rawList = legacyNotes;
      } else {
        rawList = [];
      }
    }

    final List<NoteModel> notes = [];

    for (final item in rawList) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map<String, dynamic>) {
          notes.add(NoteModel.fromMap(decoded));
        } else if (decoded is Map) {
          notes.add(
            NoteModel.fromMap(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (_) {
        // Lewati item JSON yang rusak
      }
    }

    return notes;
  }
}
