import 'package:flutter/widgets.dart';

/// Behavioural options for a tour.
@immutable
class OvermarkConfig {
  /// Creates a behaviour configuration.
  const OvermarkConfig({
    this.advanceOnBarrierTap = true,
    this.showSkip = true,
    this.showIndicator = true,
    this.animationDuration = const Duration(milliseconds: 320),
    this.animationCurve = Curves.easeOutCubic,
    this.transitionDuration = const Duration(milliseconds: 180),
    this.ensureVisible = true,
    this.dismissible = true,
    this.useRootNavigator = true,
  });

  /// Whether tapping anywhere on the dimmed area advances to the next step.
  final bool advanceOnBarrierTap;

  /// Whether the default card offers a skip control before the last step.
  final bool showSkip;

  /// Whether the default card shows progress dots.
  final bool showIndicator;

  /// Duration of the spotlight moving between steps.
  final Duration animationDuration;

  /// Curve of the spotlight moving between steps.
  final Curve animationCurve;

  /// Duration of the tour fading in and out.
  final Duration transitionDuration;

  /// Whether an anchor inside a scroll view is scrolled into view first.
  final bool ensureVisible;

  /// Whether the system back gesture or button can end the tour.
  final bool dismissible;

  /// Whether the tour is pushed onto the root navigator.
  ///
  /// Keep this true so the tour covers the whole app rather than a nested
  /// navigator such as a tab.
  final bool useRootNavigator;

  /// Returns a copy with the given fields replaced.
  OvermarkConfig copyWith({
    bool? advanceOnBarrierTap,
    bool? showSkip,
    bool? showIndicator,
    Duration? animationDuration,
    Curve? animationCurve,
    Duration? transitionDuration,
    bool? ensureVisible,
    bool? dismissible,
    bool? useRootNavigator,
  }) {
    return OvermarkConfig(
      advanceOnBarrierTap: advanceOnBarrierTap ?? this.advanceOnBarrierTap,
      showSkip: showSkip ?? this.showSkip,
      showIndicator: showIndicator ?? this.showIndicator,
      animationDuration: animationDuration ?? this.animationDuration,
      animationCurve: animationCurve ?? this.animationCurve,
      transitionDuration: transitionDuration ?? this.transitionDuration,
      ensureVisible: ensureVisible ?? this.ensureVisible,
      dismissible: dismissible ?? this.dismissible,
      useRootNavigator: useRootNavigator ?? this.useRootNavigator,
    );
  }
}
