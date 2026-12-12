import 'dart:async';

import 'package:flutter/widgets.dart';

import 'overmark_anchor.dart';
import 'overmark_event.dart';

/// The shape of the spotlight cut-out drawn around a step's anchor.
enum OvermarkShape {
  /// A rounded rectangle following the anchor's bounds.
  rrect,

  /// A circle fitted inside the anchor's bounds (inscribed).
  circle,
}

/// How a step advances through the tour.
enum OvermarkStepGate {
  /// Advance via Next, barrier tap, or [OvermarkController.next].
  none,

  /// Wait until the host calls [OvermarkController.completeAction].
  ///
  /// The spotlight hole passes taps through to the real target widget. Wire
  /// `completeAction` into that widget's `onPressed` / `onTap`, or point the
  /// step at an [OvermarkAnchor], whose tap completes it by itself.
  action,

  /// Wait until the user has typed into the highlighted text field.
  ///
  /// Like [action], the hole passes taps through so the field can be focused.
  /// The step watches [OvermarkStep.inputController]; once
  /// [OvermarkStep.inputComplete] accepts the text (by default, anything but
  /// blanks), the Next button appears. The keyboard is closed when the tour
  /// moves on.
  input,
}

/// Decides whether a step belongs in the tour, see [OvermarkStep.visibleIf].
typedef OvermarkStepCondition = FutureOr<bool> Function(BuildContext context);

/// Called before a step is shown so the host can scroll a list or load data.
typedef OvermarkStepPrepare = Future<void> Function(BuildContext context);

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
    required this.gate,
    required this.isAwaitingAction,
    required this.next,
    required this.previous,
    required this.skip,
    required this.completeAction,
    this.canGoBack = true,
  });

  /// The step currently being displayed.
  final OvermarkStep step;

  /// Zero-based position of [step] within the tour.
  final int index;

  /// Total number of steps in the tour.
  final int stepCount;

  /// Bounds of the highlighted widget, including the spotlight padding.
  final Rect anchorRect;

  /// Gate mode of the current step.
  final OvermarkStepGate gate;

  /// Whether the tour is waiting for [completeAction] on an action step.
  final bool isAwaitingAction;

  /// Advances to the next step, or finishes the tour on the last step.
  ///
  /// No-op while [isAwaitingAction] is true — call [completeAction] instead.
  final VoidCallback next;

  /// Returns to the previous step. Does nothing on the first step.
  final VoidCallback previous;

  /// Ends the tour immediately.
  final VoidCallback skip;

  /// Completes the action gate and advances (or finishes on the last step).
  ///
  /// No-op when the current step is not awaiting an action.
  final VoidCallback completeAction;

  /// Whether [previous] can go back from this step. False on the first step
  /// and on a step that opened another page with [OvermarkStep.navigate].
  final bool canGoBack;

  /// Whether [step] is the last one in the tour.
  bool get isLast => index == stepCount - 1;

  /// Whether [step] is the first one in the tour.
  bool get isFirst => index == 0;
}

/// Builds a replacement for the default explanation card.
typedef OvermarkCardBuilder = Widget Function(
  BuildContext context,
  OvermarkStepDetails details,
);

/// A secondary (dimmed) focus hole on a step, for multi-target storytelling.
@immutable
class OvermarkFocus {
  /// Creates a secondary focus target.
  ///
  /// Name the target with [anchorKey] or [anchorId] (exactly one).
  const OvermarkFocus({
    this.anchorKey,
    this.anchorId,
    this.shape,
    this.radius,
    this.padding,
  }) : assert(
          (anchorKey == null) != (anchorId == null),
          'Pass exactly one of anchorKey or anchorId.',
        );

  /// Key attached to the secondary widget, when it is not an [OvermarkAnchor].
  final GlobalKey? anchorKey;

  /// Id of the [OvermarkAnchor] wrapping the secondary widget.
  final String? anchorId;

  /// The secondary widget's context, or null while it is not mounted.
  BuildContext? get anchorContext => _anchorContext(anchorKey, anchorId);

  /// Overrides the spotlight shape for this focus only.
  final OvermarkShape? shape;

  /// Overrides the corner radius for this focus only.
  final double? radius;

  /// Overrides padding for this focus only.
  final EdgeInsets? padding;

  /// Resolves bounds, or null when the anchor is not laid out.
  Rect? resolveRect({RenderObject? ancestor}) =>
      _resolveRect(anchorContext, ancestor);
}

BuildContext? _anchorContext(GlobalKey? key, String? id) {
  if (key != null) return key.currentContext;
  if (id != null) return OvermarkAnchorRegistry.instance.contextOf(id);
  return null;
}

Rect? _resolveRect(BuildContext? context, RenderObject? ancestor) {
  if (context == null) return null;
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  return box.localToGlobal(Offset.zero, ancestor: ancestor) & box.size;
}

/// One highlighted element of a tour.
///
/// The widget to highlight is identified by [anchorKey], a [GlobalKey] attached
/// to it. A step whose anchor never mounts within the readiness timeout is
/// skipped.
@immutable
class OvermarkStep {
  /// Creates a tour step.
  ///
  /// Name the highlighted widget with [anchorKey] or [anchorId] (exactly
  /// one). At least one of [title], [message], or [cardBuilder] must be
  /// provided.
  const OvermarkStep({
    this.anchorKey,
    this.anchorId,
    this.id,
    this.title,
    this.message,
    this.shape,
    this.radius,
    this.padding,
    this.cardBuilder,
    this.gate = OvermarkStepGate.none,
    this.prepare,
    this.readinessTimeout,
    this.secondaryFocus = const <OvermarkFocus>[],
    this.visibleIf,
    this.skipIfUsed,
    this.inputController,
    this.inputComplete,
    this.navigate,
  })  : assert(
          title != null || message != null || cardBuilder != null,
          'Provide a title, a message, or a cardBuilder.',
        ),
        assert(
          (anchorKey == null) != (anchorId == null),
          'Pass exactly one of anchorKey or anchorId.',
        ),
        assert(
          gate != OvermarkStepGate.input || inputController != null,
          'An input step needs the inputController of its text field.',
        );

  /// Key attached to the widget this step highlights, when it is not wrapped
  /// in an [OvermarkAnchor].
  final GlobalKey? anchorKey;

  /// Id of the [OvermarkAnchor] wrapping the widget this step highlights.
  ///
  /// On an [OvermarkStepGate.action] step, tapping that anchor completes the
  /// step (see [OvermarkAnchor.completesAction]).
  final String? anchorId;

  /// The highlighted widget's context, or null while it is not mounted.
  BuildContext? get anchorContext => _anchorContext(anchorKey, anchorId);

  /// Optional stable name for this step, reported in [OvermarkEvent.stepId].
  ///
  /// Indexes shift when steps are added or removed; an id keeps analytics
  /// comparable across versions of a tour.
  final String? id;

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

  /// How this step advances. Defaults to [OvermarkStepGate.none].
  final OvermarkStepGate gate;

  /// Optional work before the step is shown (scroll a list, fetch data, …).
  final OvermarkStepPrepare? prepare;

  /// Overrides [OvermarkConfig.readinessTimeout] for this step only.
  final Duration? readinessTimeout;

  /// Additional dimmed holes for context (best-effort; missing anchors ignored).
  final List<OvermarkFocus> secondaryFocus;

  /// Leaves the step out of the tour when this returns false.
  ///
  /// Checked once, when the tour starts, for every step; the tour then runs
  /// over the steps that remain, so progress reads "Step 1 of 3" rather than
  /// counting the hidden ones. A tour whose steps are all hidden returns
  /// `notShown` (and `showOnce` does not mark it).
  ///
  /// ```dart
  /// OvermarkStep(
  ///   anchorId: 'export',
  ///   title: 'Export',
  ///   visibleIf: (context) => Plan.of(context).isPro,
  /// )
  /// ```
  final OvermarkStepCondition? visibleIf;

  /// Leaves the step out of the tour when the user has already used the
  /// feature with this id, as recorded by `Overmark.markUsed` or an
  /// [OvermarkAnchor] with `marksUsed: true`.
  ///
  /// Checked once, when the tour starts, like [visibleIf].
  final String? skipIfUsed;

  /// The controller of the text field an [OvermarkStepGate.input] step waits
  /// on. Required for input steps, ignored otherwise.
  final TextEditingController? inputController;

  /// Whether the text typed so far completes an [OvermarkStepGate.input]
  /// step. Defaults to any text that is not only whitespace.
  final bool Function(String text)? inputComplete;

  /// Opens the page this step's anchor lives on, for a tour that continues
  /// on another screen.
  ///
  /// The tour steps off the screen while this runs, so it can push a route
  /// (or call your router); then the step waits for its anchor on the new
  /// page and the tour comes back on top of it. Back is not offered on this
  /// step, because the earlier steps are on the page underneath.
  ///
  /// ```dart
  /// OvermarkStep(
  ///   anchorId: 'export',
  ///   title: 'Export your week',
  ///   navigate: (context) async {
  ///     unawaited(Navigator.of(context).push(ReportsPage.route()));
  ///   },
  /// )
  /// ```
  ///
  /// Do not await a pushed route's result here: it completes only when that
  /// page closes. The context is the one the tour was started with while it
  /// is mounted, and otherwise one under the same navigator.
  final OvermarkStepPrepare? navigate;

  /// Resolves the anchor's current bounds, or null when it is not laid out.
  ///
  /// Pass [ancestor] to receive coordinates relative to that render object
  /// rather than the global coordinate space.
  Rect? resolveRect({RenderObject? ancestor}) =>
      _resolveRect(anchorContext, ancestor);
}
