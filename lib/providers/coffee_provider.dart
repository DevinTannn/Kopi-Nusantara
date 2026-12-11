// Mengelola status data kopi, pencarian, pemfilteran,
// serta pengelolaan daftar kopi favorit secara terpusat.

import 'package:flutter/material.dart';
import 'package:kopi_nusantara/models/coffe_model.dart';

class CoffeeProvider extends ChangeNotifier {
  // Daftar seluruh data kopi
  final List<Coffee> _coffees = [];

  // Menyimpan ID kopi yang masuk daftar favorit
  final List<int> _favoriteIds = [];

  // Status pencarian dan filter
  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  // Daftar kopi setelah difilter dan dicari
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

  // Daftar objek Coffee yang difavoritkan
  List<Coffee> get favoriteCoffees {
    return _coffees
        .where((coffee) => _favoriteIds.contains(coffee.id))
        .toList();
  }

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  // Mengisi daftar kopi awal
  void setCoffees(List<Coffee> items) {
    _coffees
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  // Mengubah kata kunci pencarian
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Mengubah kategori filter (provinsi, jenis, atau proses)
  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  // Mengecek apakah kopi sudah difavoritkan berdasarkan id
  bool isFavorite(Coffee coffee) {
    return _favoriteIds.contains(coffee.id);
  }

  // Menambah atau menghapus kopi dari favorit
  void toggleFavorite(Coffee coffee) {
    if (_favoriteIds.contains(coffee.id)) {
      _favoriteIds.remove(coffee.id);
    } else {
      _favoriteIds.add(coffee.id);
    }
    notifyListeners();
  }
}
