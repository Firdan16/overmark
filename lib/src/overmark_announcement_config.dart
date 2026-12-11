import 'package:flutter/material.dart';

/// Presentation and interaction options for an announcement sheet.
@immutable
class OvermarkAnnouncementConfig {
  /// Creates announcement configuration.
  const OvermarkAnnouncementConfig({
    this.dismissible = true,
    this.showCloseButton = true,
    this.showDragHandle = true,
    this.showItemDividers = false,
    this.maxHeightFactor = 0.9,
    this.animationDuration = const Duration(milliseconds: 280),
    this.animationCurve = Curves.easeOutCubic,
    this.backgroundColor,
    this.radius = 28,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 20),
    this.elevation = 12,
    this.closeLabel = 'Got it',
    this.useRootNavigator = true,
  }) : assert(maxHeightFactor > 0 && maxHeightFactor <= 1),
       assert(radius >= 0),
       assert(elevation >= 0);

  /// Whether back, barrier, and drag can dismiss the sheet.
  final bool dismissible;

  /// Whether the close action is shown.
  final bool showCloseButton;

  /// Whether a drag handle is shown.
  final bool showDragHandle;

  /// Whether dividers separate items.
  final bool showItemDividers;

  /// Maximum fraction of the available height used by the sheet.
  final double maxHeightFactor;

  /// Sheet entrance and exit duration.
  final Duration animationDuration;

  /// Sheet entrance and exit curve.
  final Curve animationCurve;

  /// Optional sheet background override.
  final Color? backgroundColor;

  /// Top corner radius.
  final double radius;

  /// Sheet content padding.
  final EdgeInsets padding;

  /// Sheet elevation.
  final double elevation;

  /// Accessible label for the close action.
  final String closeLabel;

  /// Whether the root navigator is used.
  final bool useRootNavigator;
}
