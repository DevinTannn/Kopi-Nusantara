import 'package:flutter/material.dart';

/// Dapat dipakai untuk hasil pencarian, favorit, atau catatan kosong.
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    this.icon = Icons.coffee_outlined,
    this.title = 'Belum ada data',
    this.message,
    this.buttonText,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? buttonText;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: const Color(0xFFEEDBC6),
              child: Icon(icon, size: 32, color: const Color(0xFF4A2B18)),
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, textAlign: TextAlign.center),
            ],
            if (onPressed != null && buttonText != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onPressed, child: Text(buttonText!)),
            ],
          ],
        ),
      ),
    );
  }
}
