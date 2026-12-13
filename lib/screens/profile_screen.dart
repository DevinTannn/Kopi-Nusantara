// Tampilan antarmuka halaman
// profil akun pengguna yang sedang aktif beserta tombol keluar (logout).
// tampilkan status "Anda masuk sebagai Tamu" beserta tombol
// "Masuk / Daftar Akun" yang jika diklik akan mengembalikan mereka ke halaman login.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/coffee_provider.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final coffeeProvider = context.watch<CoffeeProvider>();

    final bool isGuest = authProvider.isGuest;
    final String displayName = isGuest
        ? 'Pengguna Tamu'
        : (authProvider.userName?.isNotEmpty == true
            ? authProvider.userName!
            : 'Penikmat Kopi');
    final String displayEmail = isGuest
        ? 'Mode Tamu — beberapa fitur personal terbatas'
        : (authProvider.userEmail?.isNotEmpty == true
            ? authProvider.userEmail!
            : 'akun.kopi@nusantara.id');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 1.5,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      isGuest ? Icons.person_outline : Icons.person,
                      size: 34,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          displayEmail,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (isGuest) ...[
                          const SizedBox(height: 8),
                          Chip(
                            label: const Text('Guest Mode'),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        '${coffeeProvider.favoriteCoffees.length}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text('Kopi Favorit'),
                    ],
                  ),
                  const SizedBox(
                    height: 32,
                    child: VerticalDivider(),
                  ),
                  Column(
                    children: [
                      Text(
                        isGuest ? 'Terbatas' : 'Aktif',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text('Status Sesi'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (isGuest) ...[
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.45),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Masuk untuk menyimpan preferensi penuh',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Saat ini Anda menjelajahi katalog Kopi Nusantara sebagai tamu. Masuk atau daftar akun untuk mengelola sesi akun secara penuh.',
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                          );
                        },
                        icon: const Icon(Icons.login),
                        label: const Text('Masuk / Daftar Akun'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () async {
                  await authProvider.logout();
                  if (!context.mounted) return;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                icon: const Icon(Icons.logout),
                label: const Text('Keluar (Logout)'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}