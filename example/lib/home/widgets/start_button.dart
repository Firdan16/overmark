// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/still_motion.dart';

class StartButton extends StatelessWidget {
  const StartButton({
    super.key,
    required this.running,
    required this.pressed,
    required this.reduceMotion,
    required this.onTapDown,
    required this.onTapUp,
    required this.onTapCancel,
  });

  final bool running;
  final bool pressed;
  final bool reduceMotion;
  final VoidCallback onTapDown;
  final VoidCallback onTapUp;
  final VoidCallback onTapCancel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTapDown: (_) => onTapDown(),
      onTapUp: (_) => onTapUp(),
      onTapCancel: onTapCancel,
      child: AnimatedScale(
        scale: pressed ? 0.97 : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : pressScaleDuration(pressed, inMs: 110, outMs: 160),
        curve: pressed ? Curves.easeOut : easeOut,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
          curve: easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          decoration: BoxDecoration(
            color: running ? colors.primary : colors.onSurface,
            borderRadius: BorderRadius.circular(999),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: (running ? colors.primary : colors.onSurface)
                    .withAlpha(pressed ? 20 : 45),
                blurRadius: pressed ? 8 : 18,
                offset: Offset(0, pressed ? 2 : 6),
              ),
            ],
          ),
          child: AnimatedDefaultTextStyle(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: easeOut,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.15,
              color: running ? Colors.white : colors.surface,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  switchInCurve: easeOut,
                  transitionBuilder: (Widget child, Animation<double> anim) {
                    return FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.92, end: 1).animate(anim),
                        child: child,
                      ),
                    );
                  },
                  child: Icon(
                    running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    key: ValueKey<bool>(running),
                    size: 18,
                    color: running ? Colors.white : colors.surface,
                  ),
                ),
                const SizedBox(width: 8),
                Text(running ? 'Pause' : 'Start session'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
