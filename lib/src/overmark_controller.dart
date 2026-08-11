/// Implemented by the running tour so an [OvermarkController] can drive it.
///
/// This is an internal contract and is not exported from `package:overmark`.
abstract class OvermarkBinding {
  /// Advances to the next step, finishing the tour after the last one.
  ///
  /// No-op while an action gate is awaiting [completeAction].
  void next();

  /// Returns to the previous step.
  void previous();

  /// Completes the tour.
  void finish();

  /// Ends the tour early.
  void skip();

  /// Completes the current action gate and advances.
  void completeAction();

  /// Zero-based index of the visible step.
  int get index;

  /// Number of steps in the running tour.
  int get stepCount;

  /// Whether the current step is waiting for [completeAction].
  bool get isAwaitingAction;
}

/// Drives a running tour from outside the card, for example from a button in
/// your own UI or from a test.
///
/// Pass the same instance to `Overmark.show`. Calls made while no tour is
/// running are ignored.
class OvermarkController {
  /// Creates a detached controller.
  OvermarkController();

  OvermarkBinding? _binding;

  /// Whether a tour is currently attached to this controller.
  bool get isShowing => _binding != null;

  /// Zero-based index of the visible step, or null when no tour is running.
  int? get currentStep => _binding?.index;

  /// Number of steps in the running tour, or null when none is running.
  int? get stepCount => _binding?.stepCount;

  /// Whether the current step is waiting for [completeAction].
  bool get isAwaitingAction => _binding?.isAwaitingAction ?? false;

  /// Advances to the next step, finishing the tour after the last one.
  ///
  /// No-op while [isAwaitingAction] is true — call [completeAction] instead.
  void next() => _binding?.next();

  /// Returns to the previous step. Does nothing on the first step.
  void previous() => _binding?.previous();

  /// Completes the tour immediately, even during an action gate.
  void finish() => _binding?.finish();

  /// Ends the tour early, as the skip control does.
  void skip() => _binding?.skip();

  /// Completes the action gate on the current step and advances.
  ///
  /// Call this from the highlighted control's `onPressed` / `onTap` after
  /// your real work. No-op when the current step is not awaiting an action.
  void completeAction() => _binding?.completeAction();
}

/// Wires [controller] to a running tour. Internal to `package:overmark`.
void attachOvermarkController(
  OvermarkController controller,
  OvermarkBinding binding,
) {
  controller._binding = binding;
}

/// Unwires [controller] from a finished tour. Internal to `package:overmark`.
void detachOvermarkController(
  OvermarkController controller,
  OvermarkBinding binding,
) {
  if (identical(controller._binding, binding)) {
    controller._binding = null;
  }
}
