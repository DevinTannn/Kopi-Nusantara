import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/coffe_data.dart';
import '../providers/auth_provider.dart';
import '../providers/coffee_provider.dart';
import '../widgets/coffee_card.dart';
import '../widgets/empty_state_widget.dart';

class HomeScreen extends StatefulWidget {
  // Parameter opsional agar rute /home tetap bisa memanggil const HomeScreen().
  const HomeScreen({super.key, this.onExplore});

  final VoidCallback? onExplore;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // main.dart membuat provider kosong. Tunggu hingga build pertama selesai
    // agar notifyListeners tidak dipanggil saat Flutter menyusun widget.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CoffeeProvider>().setCoffees(coffeeList);
    });
  }

  void _explore() {
    final switchTab = widget.onExplore;
    if (switchTab != null) {
      switchTab();
    } else {
      Navigator.pushNamed(context, '/explore');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = auth.userName?.trim() ?? '';
    final greeting = auth.isGuest || name.isEmpty ? 'Tamu' : name;
    final theme = Theme.of(context);

    // Beranda menampilkan katalog lokal lengkap, sehingga pencarian pada
    // tab Jelajahi tidak ikut menyembunyikan rekomendasi di sini.
    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: const Text('Kopi Nusantara'),
        actions: [
          IconButton(
            tooltip: 'Catatan kopi',
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => Navigator.pushNamed(context, '/notes'),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Halo, $greeting!', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF392015), Color(0xFF80502E)],
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.coffee_outlined,
                            color: Color(0xFFF6D1A8), size: 32),
                        const SizedBox(height: 12),
                        const Text('Dari Gayo hingga Wamena',
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            )),
                        const SizedBox(height: 6),
                        const Text(
                          'Kenali daerah asal, proses pengolahan, dan rasa khas setiap kopi.',
                          style: TextStyle(color: Color(0xFFFFEBDD)),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFEBDD),
                            foregroundColor: const Color(0xFF392015),
                          ),
                          onPressed: _explore,
                          icon: const Icon(Icons.explore_outlined),
                          label: const Text('Jelajahi kopi'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Pilihan kopi (${coffeeList.length})',
                      style: theme.textTheme.titleLarge),
                  const SizedBox(height: 14),
                  if (coffeeList.isEmpty)
                    const EmptyStateWidget(
                      title: 'Belum ada kopi',
                      message: 'Koleksi kopi akan muncul di sini.',
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        // Wrap memberi ruang bagi nama daerah yang panjang.
                        final width = constraints.maxWidth;
                        final count = width >= 850 ? 4 : width >= 600 ? 3
                            : width >= 280 ? 2 : 1;
                        const gap = 12.0;
                        final cardWidth = (width - gap * (count - 1)) / count;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final coffee in coffeeList)
                              SizedBox(
                                key: ValueKey(coffee.id),
                                width: cardWidth,
                                child: CoffeeCard(coffee: coffee),
                              ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
