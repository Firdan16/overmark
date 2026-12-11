// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Quiet history row — display only (no fake press affordance).
class RecentRow extends StatelessWidget {
  const RecentRow({
    required this.title,
    required this.meta,
    super.key,
  });

  final String title;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 2),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.onSurface.withAlpha(14),
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.15,
                color: colors.onSurface,
              ),
            ),
          ),
          Text(
            meta,
            style: TextStyle(
              fontSize: 12,
              letterSpacing: -0.05,
              color: colors.onSurface.withAlpha(115),
              fontFeatures: const <FontFeature>[
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
