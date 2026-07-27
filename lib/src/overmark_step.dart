import 'package:flutter/widgets.dart';

/// The shape of the spotlight cut-out drawn around a step's anchor.
enum OvermarkShape {
  /// A rounded rectangle following the anchor's bounds.
  rrect,

  /// A circle large enough to contain the anchor's bounds.
  circle,
}

/// The state of the running tour, handed to [OvermarkStep.cardBuilder] so a
/// custom card can render progress and drive navigation.
@immutable
class OvermarkStepDetails {
  /// Creates the details passed to a custom card builder.
  const OvermarkStepDetails({
    required this.step,
    required this.index,
    required this.stepCount,
    required this.anchorRect,
    required this.next,
    required this.previous,
    required this.skip,
  });

  /// The step currently being displayed.
  final OvermarkStep step;

  /// Zero-based position of [step] within the tour.
  final int index;

  /// Total number of steps in the tour.
  final int stepCount;

  /// Bounds of the highlighted widget, including the spotlight padding.
  final Rect anchorRect;

  /// Advances to the next step, or finishes the tour on the last step.
  final VoidCallback next;

  /// Returns to the previous step. Does nothing on the first step.
  final VoidCallback previous;

  /// Ends the tour immediately.
  final VoidCallback skip;

  /// Whether [step] is the last one in the tour.
  bool get isLast => index == stepCount - 1;

  /// Whether [step] is the first one in the tour.
  bool get isFirst => index == 0;
}

/// Builds a replacement for the default explanation card.
typedef OvermarkCardBuilder = Widget Function(
    BuildContext context, OvermarkStepDetails details);

/// One highlighted element of a tour.
///
/// The widget to highlight is identified by [anchorKey], a [GlobalKey] attached
/// to it. A step whose anchor is not mounted when the tour starts is skipped.
@immutable
class OvermarkStep {
  /// Creates a tour step.
  ///
  /// At least one of [title], [message], or [cardBuilder] must be provided.
  const OvermarkStep({
    required this.anchorKey,
    this.title,
    this.message,
    this.shape,
    this.radius,
    this.padding,
    this.cardBuilder,
  }) : assert(
          title != null || message != null || cardBuilder != null,
          'Provide a title, a message, or a cardBuilder.',
        );

  /// Key attached to the widget this step highlights.
  final GlobalKey anchorKey;

  /// Headline shown on the default card.
  final String? title;

  /// Body copy shown on the default card.
  final String? message;

  /// Overrides the spotlight shape for this step only.
  final OvermarkShape? shape;

  /// Overrides the spotlight corner radius for this step only.
  ///
  /// Ignored when the resolved shape is [OvermarkShape.circle].
  final double? radius;

  /// Overrides how far the spotlight extends beyond the anchor for this step.
  final EdgeInsets? padding;

  /// Replaces the default card for this step only.
  final OvermarkCardBuilder? cardBuilder;

  /// Resolves the anchor's current bounds, or null when it is not laid out.
  ///
  /// Pass [ancestor] to receive coordinates relative to that render object
  /// rather than the global coordinate space.
  Rect? resolveRect({RenderObject? ancestor}) {
    final context = anchorKey.currentContext;
    if (context == null) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero, ancestor: ancestor) & box.size;
  }
}
