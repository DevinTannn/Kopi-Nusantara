import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/coffe_model.dart';
import '../providers/coffee_provider.dart';

class CoffeeCard extends StatelessWidget {
  const CoffeeCard({super.key, required this.coffee, this.onTap});

  final Coffee coffee;

  // Halaman lain dapat memasang navigasi ke DetailScreen melalui onTap.
  final VoidCallback? onTap;

  Widget _photo() {
    return Image.asset(
      coffee.image,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: Color(0xFFEEDBC6),
        child: Center(child: Icon(Icons.coffee, size: 36)),
      ),
    );
  }

  // Detail bawaan tetap berfungsi selama halaman detail kelompok disusun.
  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(aspectRatio: 2, child: _photo()),
              ),
              const SizedBox(height: 18),
              Text(coffee.name,
                  style: Theme.of(sheetContext).textTheme.headlineSmall),
              Text('${coffee.region}, ${coffee.province}'),
              const SizedBox(height: 16),
              Text(coffee.description),
              const SizedBox(height: 16),
              Text('Jenis: ${coffee.variety}'),
              Text('Proses: ${coffee.process}'),
              Text('Ketinggian: ${coffee.altitude}'),
              if (coffee.flavors.isNotEmpty)
                Text('Profil rasa: ${coffee.flavors.join(', ')}'),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Pantau perubahan favorit untuk kopi pada kartu ini saja.
    final saved = context.select<CoffeeProvider, bool>(
      (provider) => provider.isFavorite(coffee),
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFEDE3D8)),
      ),
      child: InkWell(
        onTap: onTap ?? () => _showDetails(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                AspectRatio(aspectRatio: 1.4, child: _photo()),
                Positioned(
                  top: 6,
                  right: 6,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.white),
                    tooltip: saved ? 'Hapus dari favorit' : 'Tambah ke favorit',
                    icon: Icon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      color: saved ? Colors.red.shade700 : const Color(0xFF4A2B18),
                    ),
                    onPressed: () =>
                        context.read<CoffeeProvider>().toggleFavorite(coffee),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(coffee.variety.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF875327),
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 1.2,
                      )),
                  const SizedBox(height: 4),
                  Text(coffee.name, style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold,
                  )),
                  const SizedBox(height: 4),
                  Text('${coffee.region}, ${coffee.province}',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
