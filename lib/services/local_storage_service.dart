// Berisi logika untuk mengelola penyimpanan data lokal pada perangkat
// (misalnya menggunakan SharedPreferences
// untuk menyimpan status login atau daftar favorit).

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note_model.dart';

class LocalStorageService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyIsGuest = 'is_guest';
  static const String _keyUserName = 'user_name';
  static const String _keyUserEmail = 'user_email';
  static const String _keyFavorites = 'favorite_coffee_ids';
  static const String _keyNotes = 'coffee_notes';

  Future<void> saveAuthSession({
    required bool isLoggedIn,
    required bool isGuest,
    String? userName,
    String? userEmail,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, isLoggedIn);
    await prefs.setBool(_keyIsGuest, isGuest);

    if (userName != null) {
      await prefs.setString(_keyUserName, userName);
    } else {
      await prefs.remove(_keyUserName);
    }

    if (userEmail != null) {
      await prefs.setString(_keyUserEmail, userEmail);
    } else {
      await prefs.remove(_keyUserEmail);
    }
  }

  Future getAuthSession() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'isLoggedIn': prefs.getBool(_keyIsLoggedIn) ?? false,
      'isGuest': prefs.getBool(_keyIsGuest) ?? false,
      'userName': prefs.getString(_keyUserName),
      'userEmail': prefs.getString(_keyUserEmail),
    };
  }

  Future <void> clearAuthSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyIsGuest);
    await prefs.remove(_keyUserName);
    await prefs.remove(_keyUserEmail);
  }

  Future<void> saveFavorites(List<String> coffeeIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyFavorites, coffeeIds);
  }

  Future<List<String>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyFavorites) ?? [];
  }

  Future<void> saveNotes(List<NoteModel> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedList = notes.map((note) => jsonEncode(note.toMap())).toList();
    await prefs.setStringList(_keyNotes, encodedList);
  }

  Future<List<NoteModel>> getNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_keyNotes) ?? [];
    final List<NoteModel> notes = [];
      for (final item in rawList) {
        try {
          final decoded = jsonDecode(item) as Map<String, dynamic>;
          notes.add(NoteModel.fromMap(decoded));
        } catch (_) {
          // Lewati item JSON yang rusak agar aplikasi tetap berjalan
        }
      }

    return notes;
  }
}