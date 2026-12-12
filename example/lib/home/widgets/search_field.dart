import 'dart:ui';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.dark, this.controller});

  final bool dark;

  /// Lets the 0.6 input-step demo watch what the user types.
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color:
                dark ? Colors.white.withAlpha(12) : Colors.white.withAlpha(160),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colors.onSurface.withAlpha(dark ? 32 : 20),
            ),
            boxShadow: dark
                ? null
                : <BoxShadow>[
                    BoxShadow(
                      color: colors.onSurface.withAlpha(12),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: TextField(
            controller: controller,
            style: TextStyle(
              fontSize: 15,
              letterSpacing: -0.1,
              color: colors.onSurface,
            ),
            decoration: InputDecoration(
              hintText: 'Search projects or notes',
              hintStyle: TextStyle(
                color: colors.onSurface.withAlpha(110),
                fontWeight: FontWeight.w400,
                letterSpacing: -0.1,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: colors.onSurface.withAlpha(130),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
