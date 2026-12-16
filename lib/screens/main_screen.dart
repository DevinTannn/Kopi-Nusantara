import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/coffee_provider.dart';
import '../widgets/guest_login_dialog.dart';
import 'explore_screen.dart';
import 'favorite_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const int _favoriteTabIndex = 2;
  int _index = 0;

  bool _isGuestMode(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final coffeeProvider = context.read<CoffeeProvider>();
    return auth.isGuest || !auth.isAuthenticated || coffeeProvider.isGuest;
  }

  Future<void> _select(int index) async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (index == _favoriteTabIndex && _isGuestMode(context)) {
      await GuestLoginDialog.show(
        context,
        message:
        'Masuk atau daftar akun terlebih dahulu untuk melihat dan menyimpan kopi favorit Anda.',
      );
      return;
    }

    if (!mounted) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack mempertahankan posisi gulir ketika pengguna pindah tab.
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onExplore: () => _select(1)),
          const ExploreScreen(),
          const FavoriteScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFEEDBC6),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Jelajahi',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favorit',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}