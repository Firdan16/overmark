import 'flutter_material.dart';

import 'overmark_config.dart';
import 'overmark_controller.dart';
import 'overmark_event.dart';
import 'overmark_outcome.dart';
import 'overmark_step.dart';
import 'overmark_theme.dart';
import 'widgets/overmark_overlay.dart';

/// The transparent route the tour runs in.
///
/// Running as a route rather than a bare overlay entry is what makes the
/// system back gesture end the tour, and what lets `Overmark.show` return a
/// future that completes with the [OvermarkOutcome].
class OvermarkRoute extends PopupRoute<OvermarkOutcome> {
  /// Creates the route for a tour.
  OvermarkRoute({
    required this.steps,
    required this.initialIndex,
    this.lowestIndex = 0,
    required this.theme,
    required this.labels,
    required this.config,
    this.tourController,
    this.onStepChanged,
    this.onSkip,
    this.onFinish,
    this.onActionCompleted,
    this.onEvent,
    this.onNavigate,
    this.tourId,
    super.settings,
  }) : _blockSemantics = ValueNotifier<bool>(
          config.pointerMode != OvermarkPointerMode.whisper,
        );

  /// Steps to walk through.
  final List<OvermarkStep> steps;

  /// Index of the first ready step.
  final int initialIndex;

  /// The lowest step Back can reach: 0 for the first route of a tour, and
  /// the first step on the new page after a step navigated.
  final int lowestIndex;

  /// Unresolved visual configuration.
  final OvermarkTheme theme;

  /// Text for the default card's controls.
  final OvermarkLabels labels;

  /// Behavioural options for the tour.
  final OvermarkConfig config;

  /// Optional controller for driving the tour from outside.
  ///
  /// Named `tourController` because [TransitionRoute] already owns a
  /// `controller` of its own.
  final OvermarkController? tourController;

  /// Called with the index of each step as it becomes visible.
  final ValueChanged<int>? onStepChanged;

  /// Called when the user ends the tour early.
  final VoidCallback? onSkip;

  /// Called when the user reaches the end of the tour.
  final VoidCallback? onFinish;

  /// Called the first time an action gate is completed.
  final VoidCallback? onActionCompleted;

  /// Receives step-level [OvermarkEvent]s.
  final OvermarkEventCallback? onEvent;

  /// Called with the index of a step that opens another page, just before
  /// this route closes so the page can open; the tour continues in a new
  /// route.
  final ValueChanged<int>? onNavigate;

  /// Id reported on events when the tour was started with `showOnce`.
  final String? tourId;

  /// Whether the routes below are hidden from screen readers.
  final ValueNotifier<bool> _blockSemantics;

  // The overlay paints its own scrim and owns hit testing (including the
  // pass-through hole for action steps), so the route barrier must not absorb
  // pointers — otherwise taps never reach widgets under the tour.
  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildModalBarrier() {
    // No visual barrier, but screen readers must not wander behind the scrim.
    // The overlay lifts the block in whisper mode and during action steps so
    // the real control stays reachable.
    return ValueListenableBuilder<bool>(
      valueListenable: _blockSemantics,
      builder: (BuildContext context, bool block, Widget? child) {
        return BlockSemantics(blocking: block, child: child);
      },
      child: const SizedBox.shrink(),
    );
  }

  @override
  void dispose() {
    _blockSemantics.dispose();
    super.dispose();
  }

  @override
  Duration get transitionDuration => config.transitionDuration;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return OvermarkOverlay(
      steps: steps,
      initialIndex: initialIndex,
      lowestIndex: lowestIndex,
      theme: theme,
      labels: labels,
      config: config,
      controller: tourController,
      onStepChanged: onStepChanged,
      onSkip: onSkip,
      onFinish: onFinish,
      onActionCompleted: onActionCompleted,
      onEvent: onEvent,
      tourId: tourId,
      onBlockSemanticsChanged: (bool block) {
        _blockSemantics.value = block;
      },
      onClose: (OvermarkOutcome outcome) {
        if (isActive) navigator?.pop(outcome);
      },
      onNavigate: (int index) {
        onNavigate?.call(index);
        if (isActive) navigator?.pop();
      },
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(opacity: animation, child: child);
  }
}
