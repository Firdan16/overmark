import 'package:flutter/widgets.dart';

import '../overmark_step.dart';

/// Paints the dimmed scrim with a cut-out around the highlighted widget, plus
/// a soft ring that makes the highlight read as intentional.
class SpotlightPainter extends CustomPainter {
  /// Creates a painter for a single spotlight position.
  const SpotlightPainter({
    required this.hole,
    required this.shape,
    required this.radius,
    required this.scrimColor,
    required this.borderColor,
    required this.borderWidth,
  });

  /// Bounds of the cut-out, already inflated by the spotlight padding.
  final Rect hole;

  /// Shape of the cut-out.
  final OvermarkShape shape;

  /// Corner radius used when [shape] is [OvermarkShape.rrect].
  final double radius;

  /// Colour of the dimmed area.
  final Color scrimColor;

  /// Colour of the ring around the cut-out.
  final Color borderColor;

  /// Thickness of the ring. No ring is drawn when this is zero or less.
  final double borderWidth;

  Path _cutoutPath() {
    if (shape == OvermarkShape.circle) {
      return Path()
        ..addOval(
          Rect.fromCircle(center: hole.center, radius: hole.longestSide / 2),
        );
    }
    return Path()
      ..addRRect(RRect.fromRectAndRadius(hole, Radius.circular(radius)));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cutout = _cutoutPath();
    final scrim = Path()..addRect(Offset.zero & size);

    canvas.drawPath(
      Path.combine(PathOperation.difference, scrim, cutout),
      Paint()..color = scrimColor,
    );

    if (borderWidth > 0) {
      canvas.drawPath(
        cutout,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth
          ..color = borderColor,
      );
    }
  }

  @override
  bool shouldRepaint(SpotlightPainter oldDelegate) {
    return oldDelegate.hole != hole ||
        oldDelegate.shape != shape ||
        oldDelegate.radius != radius ||
        oldDelegate.scrimColor != scrimColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth;
  }
}
