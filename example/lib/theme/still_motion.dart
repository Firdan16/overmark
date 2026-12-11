// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Strong ease-out — starts fast, settles soft (Emil / animations.dev).
const Curve easeOut = Cubic(0.23, 1.0, 0.32, 1.0);

/// Strong ease-in-out for on-screen morphs.
const Curve easeInOut = Cubic(0.77, 0.0, 0.175, 1.0);

/// Scale-down press: snappy in, soft release.
Duration pressScaleDuration(bool pressed, {int inMs = 100, int outMs = 160}) {
  return Duration(milliseconds: pressed ? inMs : outMs);
}

/// Opacity + small translateY — never scale(0); start from a visible shape.
class FadeSlide extends StatelessWidget {
  const FadeSlide({required this.animation, required this.child, super.key});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        final double t = animation.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 10),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
