import 'package:flutter/material.dart';

/// Pill-shaped filter chip for regions, flavors, or other coffee categories.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.isSelected,
    this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  static const _brown = Color(0xFF603522);
  static const _border = Color(0xFFE8D8C8);
  static const _text = Color(0xFF6C5141);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? _brown : const Color(0xFFFFFDF9),
      shape: StadiumBorder(
        side: BorderSide(color: isSelected ? _brown : _border),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : _text,
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
