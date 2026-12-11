import 'package:flutter/foundation.dart';

import 'overmark_outcome.dart';

/// What happened in a running tour.
enum OvermarkEventType {
  /// The tour was pushed and its first ready step is about to appear.
  tourStarted,

  /// A step's spotlight landed on its anchor and the card is showing.
  stepShown,

  /// A step was passed over because its anchor never became ready.
  stepUnavailable,

  /// The user completed an action gate.
  actionCompleted,

  /// The tour closed. [OvermarkEvent.outcome] says how.
  tourEnded,
}

/// One moment in a tour's life, delivered to `onEvent`.
///
/// Overmark sends nothing anywhere: forward these to your own analytics to
/// see where users drop off, how long an action step takes, or which steps
/// are skipped because their anchor never appeared.
@immutable
class OvermarkEvent {
  /// Creates an event.
  const OvermarkEvent({
    required this.type,
    this.tourId,
    this.stepIndex,
    this.stepId,
    this.stepCount,
    this.outcome,
    this.elapsed,
  });

  /// What happened.
  final OvermarkEventType type;

  /// The tour's id when it was started with `Overmark.showOnce`.
  final String? tourId;

  /// Zero-based index of the step involved.
  ///
  /// For [OvermarkEventType.tourEnded] this is the last step that was shown.
  final int? stepIndex;

  /// The [OvermarkStep.id] of the step involved, when it has one.
  final String? stepId;

  /// Number of steps in the tour.
  final int? stepCount;

  /// How the tour ended. Only set on [OvermarkEventType.tourEnded].
  final OvermarkOutcome? outcome;

  /// Time spent: on the step for [OvermarkEventType.actionCompleted], on the
  /// whole tour for [OvermarkEventType.tourEnded]. Null otherwise.
  final Duration? elapsed;

  @override
  String toString() {
    final parts = <String>[
      type.name,
      if (tourId != null) 'tour: $tourId',
      if (stepIndex != null) 'step: $stepIndex',
      if (stepId != null) 'id: $stepId',
      if (outcome != null) 'outcome: ${outcome!.name}',
      if (elapsed != null) 'elapsed: ${elapsed!.inMilliseconds}ms',
    ];
    return 'OvermarkEvent(${parts.join(', ')})';
  }
}

/// Receives [OvermarkEvent]s from a running tour.
typedef OvermarkEventCallback = void Function(OvermarkEvent event);
