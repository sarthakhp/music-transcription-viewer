import 'package:flutter/material.dart';
import '../../../design/app_colors.dart';

/// Rounded, filled text box for pasting a link to a song (YouTube or another site).
class LinkField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;

  const LinkField({super.key, required this.controller, required this.enabled});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.url,
      decoration: InputDecoration(
        hintText: 'Paste a link (YouTube or other)',
        prefixIcon: const Icon(Icons.link_rounded),
        filled: true,
        fillColor: c.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
