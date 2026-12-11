// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/still_colors.dart';
import '../../theme/still_motion.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.running,
    required this.pulse,
    required this.reduceMotion,
    super.key,
  });

  final bool running;
  final AnimationController pulse;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color live = running ? StillColors.live : colors.primary;

    return AnimatedBuilder(
      animation: pulse,
      builder: (BuildContext context, Widget? child) {
        final double p = reduceMotion ? 0.5 : pulse.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 14,
              height: 14,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  if (!running && !reduceMotion)
                    Transform.scale(
                      scale: 1 + p * 0.85,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: live.withAlpha((40 + p * 50).round()),
                        ),
                      ),
                    ),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: live,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: live.withAlpha(running ? 90 : 50),
                          blurRadius: running ? 6 : 4,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              curve: easeOut,
              style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: live.withAlpha(200),
                    letterSpacing: 0.2,
                  ),
              child: Text(running ? 'In session' : 'Ready'),
            ),
          ],
        );
      },
    );
  }
}
