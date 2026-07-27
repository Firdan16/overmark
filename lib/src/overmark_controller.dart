/// Implemented by the running tour so an [OvermarkController] can drive it.
///
/// This is an internal contract and is not exported from `package:overmark`.
abstract class OvermarkBinding {
  /// Advances to the next step, finishing the tour after the last one.
  void next();

  /// Returns to the previous step.
  void previous();

  /// Completes the tour.
  void finish();

  /// Ends the tour early.
  void skip();

  /// Zero-based index of the visible step.
  int get index;

  /// Number of steps in the running tour.
  int get stepCount;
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

  /// Advances to the next step, finishing the tour after the last one.
  void next() => _binding?.next();

  /// Returns to the previous step. Does nothing on the first step.
  void previous() => _binding?.previous();

  /// Completes the tour immediately.
  void finish() => _binding?.finish();

  /// Ends the tour early, as the skip control does.
  void skip() => _binding?.skip();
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
