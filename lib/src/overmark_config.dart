import 'package:flutter/widgets.dart';

/// Where the explanation card prefers to sit relative to the spotlight.
enum OvermarkCardPlacement {
  /// Pick the side with the most free space (below, above, end, then start).
  auto,

  /// Always try to place the card above the hole.
  above,

  /// Always try to place the card below the hole.
  below,

  /// Always try to place the card toward the start edge (RTL-aware).
  start,

  /// Always try to place the card toward the end edge (RTL-aware).
  end,
}

/// When [Overmark.showOnce] records that a tour has been shown.
enum OvermarkMarkPolicy {
  /// Mark after the first step is ready, just before the tour route is pushed.
  ///
  /// Matches the 0.1.x intent: a crash mid-tour does not replay the tour.
  onStart,

  /// Mark only when the tour finishes with [OvermarkOutcome.completed].
  onComplete,

  /// Mark when the first action gate is completed.
  ///
  /// Tours without action steps fall back to [onComplete].
  onAction,
}

/// How the scrim interacts with pointers under the tour.
enum OvermarkPointerMode {
  /// Absorb pointers on the scrim (except an armed action hole).
  modal,

  /// Pass pointers through the scrim; the card stays interactive.
  whisper,
}

/// Optional haptic feedback on tour navigation.
enum OvermarkHaptics {
  /// No haptics (default).
  off,

  /// [HapticFeedback.selectionClick] on advance / back.
  selection,

  /// [HapticFeedback.lightImpact] on advance / action complete.
  light,
}

/// Behavioural options for a tour.
@immutable
class OvermarkConfig {
  /// Creates a behaviour configuration.
  const OvermarkConfig({
    this.advanceOnBarrierTap = true,
    this.showSkip = true,
    this.showPrevious = true,
    this.showIndicator = true,
    this.animationDuration = const Duration(milliseconds: 320),
    this.animationCurve = Curves.easeOutCubic,
    this.cardMotionDuration,
    this.cardMotionCurve,
    this.transitionDuration = const Duration(milliseconds: 180),
    this.ensureVisible = true,
    this.scrollAlignment = 0.5,
    this.scrollDuration,
    this.scrollCurve,
    this.readinessTimeout = const Duration(seconds: 3),
    this.readinessInterval = const Duration(milliseconds: 50),
    this.placement = OvermarkCardPlacement.auto,
    this.dismissible = true,
    this.useRootNavigator = true,
    this.pointerMode = OvermarkPointerMode.modal,
    this.haptics = OvermarkHaptics.off,
  });

  /// Whether tapping anywhere on the dimmed area advances to the next step.
  ///
  /// Ignored while an action gate is awaiting [OvermarkController.completeAction].
  final bool advanceOnBarrierTap;

  /// Whether the default card offers a skip control before the last step.
  final bool showSkip;

  /// Whether the default card offers a back control after the first step.
  final bool showPrevious;

  /// Whether the default card shows progress dots.
  final bool showIndicator;

  /// Duration of the spotlight moving between steps (hole morph).
  final Duration animationDuration;

  /// Curve of the spotlight moving between steps (hole morph).
  final Curve animationCurve;

  /// Duration of the card Pop-in. Defaults to [animationDuration] when null.
  final Duration? cardMotionDuration;

  /// Curve of the card Pop-in. Defaults to a strong ease-out when null.
  final Curve? cardMotionCurve;

  /// Duration of the tour fading in and out.
  final Duration transitionDuration;

  /// Whether an anchor inside a scroll view is scrolled into view first.
  final bool ensureVisible;

  /// Alignment passed to [Scrollable.ensureVisible] (`0.0` leading, `0.5` center).
  final double scrollAlignment;

  /// Duration of auto-scroll. Defaults to [animationDuration] when null.
  final Duration? scrollDuration;

  /// Curve of auto-scroll. Defaults to [animationCurve] when null.
  final Curve? scrollCurve;

  /// How long to wait for an anchor to mount before skipping that step.
  final Duration readinessTimeout;

  /// How often to re-check whether an anchor has mounted.
  final Duration readinessInterval;

  /// Preferred card placement relative to the spotlight.
  final OvermarkCardPlacement placement;

  /// Whether the system back gesture or button can end the tour.
  final bool dismissible;

  /// Whether the tour is pushed onto the root navigator.
  ///
  /// Keep this true so the tour covers the whole app rather than a nested
  /// navigator such as a tab.
  final bool useRootNavigator;

  /// Whether the scrim blocks pointers ([modal]) or lets them through ([whisper]).
  ///
  /// In whisper mode [advanceOnBarrierTap] is ignored.
  final OvermarkPointerMode pointerMode;

  /// Haptic feedback on next / previous / completeAction. Off by default.
  final OvermarkHaptics haptics;

  /// Returns a copy with the given fields replaced.
  OvermarkConfig copyWith({
    bool? advanceOnBarrierTap,
    bool? showSkip,
    bool? showPrevious,
    bool? showIndicator,
    Duration? animationDuration,
    Curve? animationCurve,
    Duration? cardMotionDuration,
    Curve? cardMotionCurve,
    Duration? transitionDuration,
    bool? ensureVisible,
    double? scrollAlignment,
    Duration? scrollDuration,
    Curve? scrollCurve,
    Duration? readinessTimeout,
    Duration? readinessInterval,
    OvermarkCardPlacement? placement,
    bool? dismissible,
    bool? useRootNavigator,
    OvermarkPointerMode? pointerMode,
    OvermarkHaptics? haptics,
  }) {
    return OvermarkConfig(
      advanceOnBarrierTap: advanceOnBarrierTap ?? this.advanceOnBarrierTap,
      showSkip: showSkip ?? this.showSkip,
      showPrevious: showPrevious ?? this.showPrevious,
      showIndicator: showIndicator ?? this.showIndicator,
      animationDuration: animationDuration ?? this.animationDuration,
      animationCurve: animationCurve ?? this.animationCurve,
      cardMotionDuration: cardMotionDuration ?? this.cardMotionDuration,
      cardMotionCurve: cardMotionCurve ?? this.cardMotionCurve,
      transitionDuration: transitionDuration ?? this.transitionDuration,
      ensureVisible: ensureVisible ?? this.ensureVisible,
      scrollAlignment: scrollAlignment ?? this.scrollAlignment,
      scrollDuration: scrollDuration ?? this.scrollDuration,
      scrollCurve: scrollCurve ?? this.scrollCurve,
      readinessTimeout: readinessTimeout ?? this.readinessTimeout,
      readinessInterval: readinessInterval ?? this.readinessInterval,
      placement: placement ?? this.placement,
      dismissible: dismissible ?? this.dismissible,
      useRootNavigator: useRootNavigator ?? this.useRootNavigator,
      pointerMode: pointerMode ?? this.pointerMode,
      haptics: haptics ?? this.haptics,
    );
  }
}
