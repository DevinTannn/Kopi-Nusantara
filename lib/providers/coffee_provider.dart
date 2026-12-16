import 'package:flutter/material.dart';
import 'package:kopi_nusantara/models/coffe_model.dart';
import 'package:kopi_nusantara/services/local_storage_service.dart';

class CoffeeProvider extends ChangeNotifier {
  final LocalStorageService _storage = LocalStorageService();

  // Daftar seluruh data kopi
  final List<Coffee> _coffees = [];

  // Menyimpan ID kopi dalam bentuk String agar cocok dengan LocalStorageService
  final List<String> _favoriteIds = [];

  // Status sesi aktif
  String? _activeUserEmail;
  bool _isGuest = false;
  bool _isTogglingFavorite = false;

  // Status pencarian dan filter
  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  CoffeeProvider() {
    _initializeFromStorage();
  }

  Future<void> _initializeFromStorage() async {
    try {
      final session = await _storage.getAuthSession();
      final isGuestSession = session['isGuest'] == true;
      final emailSession =
      (session['userEmail'] ?? '').toString().trim().toLowerCase();

      await syncSession(
        userEmail: emailSession.isNotEmpty ? emailSession : null,
        isGuest: isGuestSession || emailSession.isEmpty,
      );
    } catch (_) {
      // Abaikan jika SharedPreferences belum siap saat konstruksi
    }
  }

  List<Coffee> get coffees {
    return _coffees.where((coffee) {
      final matchesCategory = _selectedCategory == 'Semua' ||
          coffee.province.toLowerCase() == _selectedCategory.toLowerCase() ||
          coffee.variety.toLowerCase() == _selectedCategory.toLowerCase() ||
          coffee.process.toLowerCase() == _selectedCategory.toLowerCase();

      final query = _searchQuery.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          coffee.name.toLowerCase().contains(query) ||
          coffee.region.toLowerCase().contains(query) ||
          coffee.province.toLowerCase().contains(query) ||
          coffee.flavors.any((flavor) => flavor.toLowerCase().contains(query));

      return matchesCategory && matchesSearch;
    }).toList();
  }

  List<Coffee> get favoriteCoffees {
    if (_isGuest || (_activeUserEmail ?? '').isEmpty) return [];
    final favSet = _favoriteIds.map((e) => e.trim()).toSet();
    return _coffees
        .where((coffee) => favSet.contains(coffee.id.toString().trim()))
        .toList();
  }

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  bool get isGuest => _isGuest;
  String? get activeUserEmail => _activeUserEmail;

  void setCoffees(List<Coffee> items) {
    _coffees
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  void clearSessionState({bool isGuest = false}) {
    _activeUserEmail = null;
    _isGuest = isGuest;
    _favoriteIds.clear();
    notifyListeners();
  }

  Future<void> syncSession({
    String? userEmail,
    bool isGuest = false,
  }) async {
    final normalizedEmail = (userEmail ?? '').trim().toLowerCase();
    final effectiveGuest = isGuest || normalizedEmail.isEmpty;

    final emailChanged = _activeUserEmail != (effectiveGuest ? null : normalizedEmail);
    final guestChanged = _isGuest != effectiveGuest;

    _activeUserEmail = effectiveGuest ? null : normalizedEmail;
    _isGuest = effectiveGuest;

    if (_isGuest || _activeUserEmail == null) {
      _favoriteIds.clear();
      notifyListeners();
      return;
    }

    if (emailChanged) {
      _favoriteIds.clear();
    }

    if (emailChanged || guestChanged || _favoriteIds.isEmpty) {
      await loadFavorites(
        userEmail: _activeUserEmail,
        isGuest: false,
      );
    } else {
      notifyListeners();
    }
  }

  Future<void> loadFavorites({
    String? userEmail,
    bool? isGuest,
  }) async {
    final session = await _storage.getAuthSession();
    final sessionGuest = session['isGuest'] == true;
    final guestMode = isGuest ?? (_isGuest || sessionGuest);

    if (guestMode) {
      _isGuest = true;
      _activeUserEmail = null;
      _favoriteIds.clear();
      notifyListeners();
      return;
    }

    final effectiveEmail = (userEmail ?? '').trim().isNotEmpty
        ? userEmail!.trim().toLowerCase()
        : ((_activeUserEmail ?? '').trim().isNotEmpty
        ? _activeUserEmail!.trim().toLowerCase()
        : (session['userEmail'] ?? '').toString().trim().toLowerCase());

    if (effectiveEmail.isEmpty) {
      _favoriteIds.clear();
      notifyListeners();
      return;
    }

    _activeUserEmail = effectiveEmail;
    _isGuest = false;

    final savedIds = await _storage.getFavorites(
      userEmail: effectiveEmail,
      isGuest: false,
    );

    // Pastikan sesi tidak keburu berubah menjadi Tamu/akun lain saat async selesai
    if (_isGuest ||
        (_activeUserEmail != null && _activeUserEmail != effectiveEmail)) {
      return;
    }

    final cleanedIds = savedIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    _favoriteIds
      ..clear()
      ..addAll(cleanedIds);
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  bool isFavorite(Coffee coffee) {
    if (_isGuest || (_activeUserEmail ?? '').trim().isEmpty) return false;
    return _favoriteIds.contains(coffee.id.toString().trim());
  }

  Future<bool> toggleFavorite(
      Coffee coffee, {
        bool? isGuest,
      }) async {
    if (_isTogglingFavorite) return false;
    _isTogglingFavorite = true;

    try {
      final session = await _storage.getAuthSession();
      final sessionEmail =
      (session['userEmail'] ?? '').toString().trim().toLowerCase();
      final guestMode = isGuest ??
          (_isGuest ||
              (session['isGuest'] == true) ||
              ((_activeUserEmail ?? '').trim().isEmpty && sessionEmail.isEmpty));

      if (guestMode) {
        _isGuest = true;
        _favoriteIds.clear();
        notifyListeners();
        return false;
      }

      final effectiveEmail = ((_activeUserEmail ?? '').trim().isNotEmpty
          ? _activeUserEmail!
          : sessionEmail)
          .trim()
          .toLowerCase();

      if (effectiveEmail.isEmpty) {
        return false;
      }

      _activeUserEmail = effectiveEmail;
      _isGuest = false;

      final previousIds = List<String>.from(_favoriteIds);
      final idStr = coffee.id.toString().trim();
      if (idStr.isEmpty) return false;

      if (_favoriteIds.contains(idStr)) {
        _favoriteIds.remove(idStr);
      } else {
        _favoriteIds.add(idStr);
      }

      try {
        await _storage.saveFavorites(
          _favoriteIds,
          userEmail: effectiveEmail,
          isGuest: false,
        );
        notifyListeners();
        return true;
      } catch (_) {
        _favoriteIds
          ..clear()
          ..addAll(previousIds);
        notifyListeners();
        return false;
      }
    } finally {
      _isTogglingFavorite = false;
    }
  }
}