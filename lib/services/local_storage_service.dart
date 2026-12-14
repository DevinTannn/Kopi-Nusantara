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
    }
    if (userEmail != null) {
      await prefs.setString(_keyUserEmail, userEmail);
    }
    return null;
  }

  Future> getAuthSession() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'isLoggedIn': prefs.getBool(_keyIsLoggedIn) ?? false,
      'isGuest': prefs.getBool(_keyIsGuest) ?? false,
      'userName': prefs.getString(_keyUserName),
      'userEmail': prefs.getString(_keyUserEmail),
    };
  }

  Future<void> clearAuthSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyIsGuest);
    await prefs.remove(_keyUserName);
    await prefs.remove(_keyUserEmail);
    return null;
  }

  Future<void> saveFavorites(List<String> coffeeIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyFavorites, coffeeIds);
    return null;
  }

  Future<List<String>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyFavorites) ?? [];
  }

  Future<void> saveNotes(List<NoteModel> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedList = notes.map((note) => jsonEncode(note.toMap())).toList();
    await prefs.setStringList(_keyNotes, encodedList);
    return null;
  }

  Future<List<NoteModel>> getNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_keyNotes) ?? [];
    return rawList.map((item) {
      final decoded = jsonDecode(item) as Map<String, dynamic>;
      return NoteModel.fromMap(decoded);
    }).toList();
  }
}