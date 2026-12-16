import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/coffe_model.dart';
import '../providers/auth_provider.dart';
import '../providers/coffee_provider.dart';
import 'guest_login_dialog.dart';

class CoffeeCard extends StatelessWidget {
  const CoffeeCard({super.key, required this.coffee, this.onTap});

  final Coffee coffee;

  // Halaman lain dapat memasang navigasi ke DetailScreen melalui onTap.
  final VoidCallback? onTap;

  Widget _photo({BoxFit fit = BoxFit.contain}) {
    return Image.asset(
      coffee.image,
      fit: fit,
      alignment: Alignment.center,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: Color(0xFFEEDBC6),
        child: Center(
          child: Icon(Icons.coffee, size: 36, color: Color(0xFF4A2B18)),
        ),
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
                child: AspectRatio(aspectRatio: 1.6, child: _photo()),
              ),
              const SizedBox(height: 18),
              Text(
                coffee.name,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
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
    // Pantau perubahan favorit dan status tamu untuk kopi pada kartu ini saja.
    final isGuestMode = context.select<AuthProvider, bool>(
          (auth) => auth.isGuest || !auth.isAuthenticated,
    ) ||
        context.select<CoffeeProvider, bool>((provider) => provider.isGuest);

    final saved = context.select<CoffeeProvider, bool>(
          (provider) => !isGuestMode && provider.isFavorite(coffee),
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: const Color(0xFFFFFDF9),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Container(
                    height: 132,
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE4D1BE),
                        width: 1,
                      ),
                    ),
                    child: _photo(),
                  ),
                ),
                Positioned(
                  top: 16,
                  right: 16,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.white),
                    tooltip:
                    saved ? 'Hapus dari favorit' : 'Tambah ke favorit',
                    icon: Icon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      color: saved
                          ? Colors.red.shade700
                          : const Color(0xFF4A2B18),
                    ),
                    onPressed: () async {
                      final auth = context.read<AuthProvider>();
                      final coffeeProvider = context.read<CoffeeProvider>();
                      final guest = auth.isGuest ||
                          !auth.isAuthenticated ||
                          coffeeProvider.isGuest;

                      if (guest) {
                        await GuestLoginDialog.show(
                          context,
                          coffeeName: coffee.name,
                          imageAsset: coffee.image,
                        );
                        return;
                      }

                      await coffeeProvider.toggleFavorite(
                        coffee,
                        isGuest: false,
                      );
                    },
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coffee.variety.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF875327),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    coffee.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${coffee.region}, ${coffee.province}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}