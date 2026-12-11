import 'package:flutter/material.dart';

/// Search input used on the coffee discovery screen.
class SearchBarWidget extends StatelessWidget {
  const SearchBarWidget({
    super.key,
    this.controller,
    this.onChanged,
    this.hintText = 'Cari nama kopi atau daerah...',
  });

  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE9D8C7)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          color: Color(0xFF3D281F),
          fontSize: 13,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            color: Color(0xFF9B8B7E),
            fontSize: 12,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 19,
            color: Color(0xFF9B8170),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 42,
            minHeight: 48,
          ),
          suffixIcon: controller == null
              ? null
              : ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller!,
                  builder: (context, value, child) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            controller!.clear();
                            onChanged?.call('');
                          },
                          icon: const Icon(Icons.close, size: 17),
                          color: const Color(0xFF9B8170),
                        ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}
