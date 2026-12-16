import 'package:flutter/material.dart';

class GuestLoginDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? imageAsset;

  const GuestLoginDialog({
    super.key,
    this.title = 'Simpan kopi favorit Anda',
    this.message =
    'Masuk atau daftar akun agar koleksi kopi favorit Anda tersimpan.',
    this.imageAsset,
  });

  static Future<void> show(
      BuildContext context, {
        String? coffeeName,
        String? imageAsset,
        String? message,
      }) {
    final resolvedTitle = (coffeeName != null && coffeeName.trim().isNotEmpty)
        ? 'Simpan favorit ${coffeeName.trim()}'
        : 'Simpan kopi favorit Anda';

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return GuestLoginDialog(
          title: resolvedTitle,
          imageAsset: imageAsset,
          message: message ??
              'Masuk atau daftar akun agar koleksi kopi favorit Anda tersimpan.',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFFAF6F0),
      surfaceTintColor: const Color(0xFFFAF6F0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE4D1BE)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close,
                    size: 22,
                    color: Color(0xFF4B2818),
                  ),
                  tooltip: 'Tutup',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFF3EAE0),
                  border: Border.all(
                    color: const Color(0xFFD7C0A8),
                    width: 1.5,
                  ),
                ),
                child: ClipOval(
                  child: (imageAsset != null && imageAsset!.trim().isNotEmpty)
                      ? Image.asset(
                    imageAsset!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.coffee,
                        size: 34,
                        color: Color(0xFF4B2818),
                      );
                    },
                  )
                      : const Icon(
                    Icons.coffee,
                    size: 34,
                    color: Color(0xFF4B2818),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                  color: Color(0xFF2B1B15),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: Color(0xFF6E5449),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.pushNamed(context, '/login');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4B2818),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.pushNamed(context, '/register');
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF4B2818),
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 12,
                  ),
                ),
                child: const Text(
                  'Register',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}