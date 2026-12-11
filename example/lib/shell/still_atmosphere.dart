// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/still_colors.dart';

/// Atmospheric wash + soft radial accent behind the home shell.
class StillAtmosphere extends StatelessWidget {
  const StillAtmosphere({
    required this.dark,
    required this.running,
    required this.reduceMotion,
    required this.sessionBreath,
    required this.accent,
    super.key,
  });

  final bool dark;
  final bool running;
  final bool reduceMotion;
  final AnimationController sessionBreath;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const <Color>[
                        Color(0xFF12141A),
                        Color(0xFF0C0D10),
                        Color(0xFF10131A),
                      ]
                    : const <Color>[
                        Color(0xFFF8F7F3),
                        Color(0xFFF1F0EB),
                        Color(0xFFECEAE4),
                      ],
                stops: const <double>[0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
        Positioned(
          top: -80,
          right: -60,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: sessionBreath,
              builder: (BuildContext context, Widget? child) {
                final double breath = reduceMotion ? 0 : sessionBreath.value;
                return Opacity(
                  opacity: running ? 0.22 + breath * 0.12 : 0.14,
                  child: Container(
                    width: 280 + breath * 24,
                    height: 280 + breath * 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: <Color>[
                          (running ? StillColors.live : accent)
                              .withAlpha(dark ? 70 : 55),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
