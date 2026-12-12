// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/still_motion.dart';

class ProgressTrack extends StatelessWidget {
  const ProgressTrack({
    required this.progress,
    required this.dark,
    required this.reduceMotion,
    required this.enter,
    super.key,
  });

  final double progress;
  final bool dark;
  final bool reduceMotion;
  final AnimationController enter;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Animation<double> fill = CurvedAnimation(
      parent: enter,
      curve: const Interval(0.35, 0.75, curve: easeOut),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 3,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(
              color: colors.onSurface.withAlpha(dark ? 28 : 18),
            ),
            AnimatedBuilder(
              animation: fill,
              builder: (BuildContext context, Widget? child) {
                final double t = reduceMotion ? 1 : fill.value;
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress * t,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.onSurface.withAlpha(200),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
