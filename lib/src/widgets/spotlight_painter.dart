import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../overmark_step.dart';

/// A secondary hole drawn with reduced clarity.
@immutable
class SpotlightSecondaryHole {
  /// Creates a secondary hole description.
  const SpotlightSecondaryHole({
    required this.rect,
    required this.shape,
    required this.radius,
  });

  /// Bounds of the secondary cut-out.
  final Rect rect;

  /// Shape of the secondary cut-out.
  final OvermarkShape shape;

  /// Corner radius when [shape] is [OvermarkShape.rrect].
  final double radius;
}

/// Paints the dimmed scrim with cut-outs, optional soft rim / glow, and
/// secondary focus layers.
class SpotlightPainter extends CustomPainter {
  /// Creates a painter for the current spotlight frame.
  const SpotlightPainter({
    required this.hole,
    required this.shape,
    required this.radius,
    required this.scrimColor,
    required this.borderColor,
    required this.borderWidth,
    this.rimBlur = 0,
    this.rimColor,
    this.glowBlur = 0,
    this.glowColor,
    this.pulseScale = 1,
    this.secondaryHoles = const <SpotlightSecondaryHole>[],
    this.secondaryHoleStrength = 0.4,
  });

  /// Bounds of the primary cut-out, already inflated by padding.
  final Rect hole;

  /// Shape of the primary cut-out.
  final OvermarkShape shape;

  /// Corner radius used when [shape] is [OvermarkShape.rrect].
  final double radius;

  /// Colour of the dimmed area.
  final Color scrimColor;

  /// Colour of the ring around the cut-out.
  final Color borderColor;

  /// Thickness of the ring. No ring is drawn when this is zero or less.
  final double borderWidth;

  /// Soft rim blur (concentric strokes). `0` = hard edge.
  final double rimBlur;

  /// Soft rim colour.
  final Color? rimColor;

  /// Outer glow blur. `0` disables glow.
  final double glowBlur;

  /// Outer glow colour.
  final Color? glowColor;

  /// Pulse scale around the hole center (`1` = none).
  final double pulseScale;

  /// Secondary dimmed holes.
  final List<SpotlightSecondaryHole> secondaryHoles;

  /// How open secondary holes are (`0`–`1`).
  final double secondaryHoleStrength;

  Path _pathFor(Rect rect, OvermarkShape holeShape, double holeRadius) {
    final scaled = _scaled(rect);
    if (holeShape == OvermarkShape.circle) {
      // Inscribed circle — stays inside the anchor. longestSide would explode
      // on wide targets (e.g. Expanded nav slots) and make morphs jump.
      return Path()
        ..addOval(
          Rect.fromCircle(
            center: scaled.center,
            radius: scaled.shortestSide / 2,
          ),
        );
    }
    return Path()
      ..addRRect(RRect.fromRectAndRadius(scaled, Radius.circular(holeRadius)));
  }

  Rect _scaled(Rect rect) {
    if ((pulseScale - 1).abs() < 0.0001) return rect;
    return Rect.fromCenter(
      center: rect.center,
      width: rect.width * pulseScale,
      height: rect.height * pulseScale,
    );
  }

  void _drawSoftRing(
    Canvas canvas,
    Path path,
    Color color,
    double blur,
  ) {
    if (blur <= 0) return;
    final steps = blur.clamp(2, 12).round();
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = blur * t * 0.55
          ..color = color.withAlpha(
            ((color.a * 255.0) * (1 - t) * 0.45).round().clamp(0, 255),
          ),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final primary = _pathFor(hole, shape, radius);
    final strength = secondaryHoleStrength.clamp(0.0, 1.0);
    final needsLayer = secondaryHoles.isNotEmpty && strength > 0;

    if (needsLayer) {
      canvas.saveLayer(bounds, Paint());
      canvas.drawRect(bounds, Paint()..color = scrimColor);
      canvas.drawPath(primary, Paint()..blendMode = ui.BlendMode.clear);
      final veilAlpha =
          ((scrimColor.a * 255.0) * (1.0 - strength)).round().clamp(0, 255);
      final veil = scrimColor.withAlpha(veilAlpha);
      for (final secondary in secondaryHoles) {
        final path =
            _pathFor(secondary.rect, secondary.shape, secondary.radius);
        canvas.drawPath(path, Paint()..blendMode = ui.BlendMode.clear);
        if (veilAlpha > 0) {
          canvas.drawPath(path, Paint()..color = veil);
        }
      }
      canvas.restore();
    } else {
      final scrim = Path()..addRect(bounds);
      canvas.drawPath(
        Path.combine(PathOperation.difference, scrim, primary),
        Paint()..color = scrimColor,
      );
    }

    final rim = rimColor ?? borderColor;
    if (glowBlur > 0 && glowColor != null) {
      _drawSoftRing(canvas, primary, glowColor!, glowBlur);
    }
    if (rimBlur > 0) {
      _drawSoftRing(canvas, primary, rim, rimBlur);
    }

    if (borderWidth > 0) {
      canvas.drawPath(
        primary,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth
          ..color = borderColor,
      );
    }
  }

  @override
  bool shouldRepaint(SpotlightPainter oldDelegate) {
    if (oldDelegate.hole != hole ||
        oldDelegate.shape != shape ||
        oldDelegate.radius != radius ||
        oldDelegate.scrimColor != scrimColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.rimBlur != rimBlur ||
        oldDelegate.rimColor != rimColor ||
        oldDelegate.glowBlur != glowBlur ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.pulseScale != pulseScale ||
        oldDelegate.secondaryHoleStrength != secondaryHoleStrength ||
        oldDelegate.secondaryHoles.length != secondaryHoles.length) {
      return true;
    }
    for (var i = 0; i < secondaryHoles.length; i++) {
      final SpotlightSecondaryHole a = secondaryHoles[i];
      final SpotlightSecondaryHole b = oldDelegate.secondaryHoles[i];
      if (a.rect != b.rect || a.shape != b.shape || a.radius != b.radius) {
        return true;
      }
    }
    return false;
  }
}
