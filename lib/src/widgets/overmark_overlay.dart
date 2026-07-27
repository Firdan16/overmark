import 'dart:async';

import 'package:flutter/material.dart';

import '../overmark_config.dart';
import '../overmark_controller.dart';
import '../overmark_outcome.dart';
import '../overmark_step.dart';
import '../overmark_theme.dart';
import 'overmark_card.dart';
import 'spotlight_painter.dart';

/// Renders the running tour: the scrim with its cut-out, and the card that
/// explains the highlighted widget.
///
/// This is pushed by `Overmark.show` and is not meant to be used directly.
class OvermarkOverlay extends StatefulWidget {
  /// Creates the tour overlay.
  const OvermarkOverlay({
    required this.steps,
    required this.theme,
    required this.labels,
    required this.config,
    required this.onClose,
    this.controller,
    this.onStepChanged,
    this.onSkip,
    this.onFinish,
    super.key,
  });

  /// Steps to walk through, already filtered to those with a mounted anchor.
  final List<OvermarkStep> steps;

  /// Unresolved visual configuration; resolved against the ambient theme.
  final OvermarkTheme theme;

  /// Text for the default card's controls.
  final OvermarkLabels labels;

  /// Behavioural options for the tour.
  final OvermarkConfig config;

  /// Called once with the reason the tour ended.
  final ValueChanged<OvermarkOutcome> onClose;

  /// Optional controller for driving the tour from outside.
  final OvermarkController? controller;

  /// Called with the index of each step as it becomes visible.
  final ValueChanged<int>? onStepChanged;

  /// Called when the user ends the tour early.
  final VoidCallback? onSkip;

  /// Called when the user reaches the end of the tour.
  final VoidCallback? onFinish;

  @override
  State<OvermarkOverlay> createState() => _OvermarkOverlayState();
}

class _OvermarkOverlayState extends State<OvermarkOverlay>
    with WidgetsBindingObserver
    implements OvermarkBinding {
  int _index = 0;
  bool _closed = false;
  ScrollPosition? _position;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final controller = widget.controller;
    if (controller != null) attachOvermarkController(controller, this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onStepShown();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _position?.removeListener(_handleScroll);
    final controller = widget.controller;
    if (controller != null) detachOvermarkController(controller, this);
    super.dispose();
  }

  /// Keeps the cut-out aligned with its anchor across rotation and resize.
  @override
  void didChangeMetrics() {
    if (mounted) setState(() {});
  }

  @override
  int get index => _index;

  @override
  int get stepCount => widget.steps.length;

  @override
  void next() => _advance();

  @override
  void previous() => _retreat();

  @override
  void finish() => _close(OvermarkOutcome.completed);

  @override
  void skip() => _close(OvermarkOutcome.skipped);

  void _handleScroll() {
    if (mounted) setState(() {});
  }

  void _close(OvermarkOutcome outcome) {
    if (_closed) return;
    _closed = true;
    if (outcome == OvermarkOutcome.completed) widget.onFinish?.call();
    if (outcome == OvermarkOutcome.skipped) widget.onSkip?.call();
    widget.onClose(outcome);
  }

  void _advance() {
    if (_closed) return;
    // Anchors can scroll away mid-tour; skip any step that lost its position.
    var next = _index + 1;
    while (next < widget.steps.length &&
        widget.steps[next].resolveRect() == null) {
      next += 1;
    }
    if (next >= widget.steps.length) {
      _close(OvermarkOutcome.completed);
    } else {
      setState(() => _index = next);
      _onStepShown();
    }
  }

  void _retreat() {
    if (_closed) return;
    var previous = _index - 1;
    while (previous >= 0 && widget.steps[previous].resolveRect() == null) {
      previous -= 1;
    }
    if (previous < 0) return;
    setState(() => _index = previous);
    _onStepShown();
  }

  void _onStepShown() {
    widget.onStepChanged?.call(_index);
    _attachScrollPosition();
    unawaited(_ensureVisible());
  }

  /// Tracks the anchor's scroll position so the cut-out follows it while the
  /// list settles into place.
  void _attachScrollPosition() {
    final anchorContext = widget.steps[_index].anchorKey.currentContext;
    final position = anchorContext == null
        ? null
        : Scrollable.maybeOf(anchorContext)?.position;
    if (identical(position, _position)) return;
    _position?.removeListener(_handleScroll);
    _position = position;
    _position?.addListener(_handleScroll);
  }

  Future<void> _ensureVisible() async {
    if (!widget.config.ensureVisible || !mounted) return;
    final anchorContext = widget.steps[_index].anchorKey.currentContext;
    if (anchorContext == null) return;

    // Only scroll when the anchor is actually out of view, so a tour over
    // already-visible widgets never shifts the page under the user.
    final rect = widget.steps[_index].resolveRect();
    final viewport = Offset.zero & MediaQuery.sizeOf(context);
    if (rect != null &&
        rect.top >= viewport.top &&
        rect.bottom <= viewport.bottom) {
      return;
    }

    await Scrollable.ensureVisible(
      anchorContext,
      alignment: 0.5,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : widget.config.animationDuration,
      curve: widget.config.animationCurve,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final rect = step.resolveRect();
    if (rect == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _advance();
      });
      return const SizedBox.shrink();
    }

    final theme = widget.theme.resolve(context);
    final padding = step.padding ?? theme.spotlightPadding;
    final spotlight = Rect.fromLTRB(
      rect.left - padding.left,
      rect.top - padding.top,
      rect.right + padding.right,
      rect.bottom + padding.bottom,
    );

    final isScrolling = _position?.isScrollingNotifier.value ?? false;
    final duration = MediaQuery.disableAnimationsOf(context) || isScrolling
        ? Duration.zero
        : widget.config.animationDuration;

    final details = OvermarkStepDetails(
      step: step,
      index: _index,
      stepCount: widget.steps.length,
      anchorRect: spotlight,
      next: _advance,
      previous: _retreat,
      skip: skip,
    );

    final card = step.cardBuilder?.call(context, details) ??
        OvermarkCard(
          details: details,
          theme: theme,
          labels: widget.labels,
          config: widget.config,
        );

    return PopScope(
      canPop: widget.config.dismissible,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.config.advanceOnBarrierTap ? _advance : null,
        child: TweenAnimationBuilder<Rect?>(
          tween: RectTween(end: spotlight),
          duration: duration,
          curve: widget.config.animationCurve,
          builder: (context, animatedRect, child) {
            final hole = animatedRect ?? spotlight;
            return Stack(
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: SpotlightPainter(
                      hole: hole,
                      shape: step.shape ?? OvermarkShape.rrect,
                      radius: step.radius ?? theme.spotlightRadius,
                      scrimColor: theme.scrimColor!,
                      borderColor: theme.spotlightBorderColor!,
                      borderWidth: theme.spotlightBorderWidth,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomSingleChildLayout(
                    delegate: _CardLayoutDelegate(
                      hole: spotlight,
                      margin: theme.cardMargin,
                      gap: theme.cardGap,
                      viewPadding: MediaQuery.paddingOf(context),
                    ),
                    child: child,
                  ),
                ),
              ],
            );
          },
          child: card,
        ),
      ),
    );
  }
}

/// Places the card below the spotlight when it fits, above it otherwise, and
/// clamps it inside the safe area when neither side has room.
class _CardLayoutDelegate extends SingleChildLayoutDelegate {
  const _CardLayoutDelegate({
    required this.hole,
    required this.margin,
    required this.gap,
    required this.viewPadding,
  });

  final Rect hole;
  final EdgeInsets margin;
  final double gap;
  final EdgeInsets viewPadding;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width = (constraints.maxWidth - margin.horizontal).clamp(
      0.0,
      constraints.maxWidth,
    );
    final maxHeight =
        (constraints.maxHeight - margin.vertical - viewPadding.vertical).clamp(
      0.0,
      constraints.maxHeight,
    );
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final minY = margin.top + viewPadding.top;
    final rawMaxY =
        size.height - margin.bottom - viewPadding.bottom - childSize.height;
    final maxY = rawMaxY < minY ? minY : rawMaxY;

    final below = hole.bottom + gap;
    final above = hole.top - gap - childSize.height;

    final double dy;
    if (below <= maxY) {
      dy = below;
    } else if (above >= minY) {
      dy = above;
    } else {
      dy = below.clamp(minY, maxY);
    }
    return Offset(margin.left, dy);
  }

  @override
  bool shouldRelayout(_CardLayoutDelegate oldDelegate) {
    return oldDelegate.hole != hole ||
        oldDelegate.margin != margin ||
        oldDelegate.gap != gap ||
        oldDelegate.viewPadding != viewPadding;
  }
}
