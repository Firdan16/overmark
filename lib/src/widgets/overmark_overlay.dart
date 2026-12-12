import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import '../flutter_material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../overmark_anchor.dart';
import '../overmark_config.dart';
import '../overmark_controller.dart';
import '../overmark_event.dart';
import '../overmark_haptics.dart';
import '../overmark_keys.dart';
import '../overmark_outcome.dart';
import '../overmark_readiness.dart';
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
    required this.initialIndex,
    this.lowestIndex = 0,
    required this.theme,
    required this.labels,
    required this.config,
    required this.onClose,
    this.controller,
    this.onStepChanged,
    this.onSkip,
    this.onFinish,
    this.onActionCompleted,
    this.onEvent,
    this.tourId,
    this.onBlockSemanticsChanged,
    this.onNavigate,
    super.key,
  });

  /// Steps to walk through.
  final List<OvermarkStep> steps;

  /// Index of the first ready step.
  final int initialIndex;

  /// The lowest step Back can reach in this route.
  final int lowestIndex;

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

  /// Called the first time an action gate is completed.
  final VoidCallback? onActionCompleted;

  /// Receives step-level [OvermarkEvent]s.
  final OvermarkEventCallback? onEvent;

  /// Id reported on events when the tour was started with `showOnce`.
  final String? tourId;

  /// Called with whether the app behind the tour should be hidden from
  /// screen readers. False in whisper mode and while an action step waits,
  /// so the real control stays reachable.
  final ValueChanged<bool>? onBlockSemanticsChanged;

  /// Called instead of showing a step that opens another page
  /// ([OvermarkStep.navigate]); the route closes and the tour continues in a
  /// new one.
  final ValueChanged<int>? onNavigate;

  @override
  State<OvermarkOverlay> createState() => _OvermarkOverlayState();
}

class _OvermarkOverlayState extends State<OvermarkOverlay>
    with TickerProviderStateMixin, WidgetsBindingObserver
    implements OvermarkBinding {
  late int _index;
  bool _closed = false;
  bool _navigating = false;
  bool _actionCompleted = false;
  bool _actionArmed = false;
  bool _actionNotified = false;
  ScrollPosition? _position;
  _DockSide? _lockedDock;
  int? _lockedDockStep;
  AnimationController? _pulse;

  /// True while [OvermarkStep.prepare] scrolls the next anchor into place.
  bool _awaitingAnchor = false;

  /// Card fading out on the current hole before travel/reveal.
  bool _exiting = false;

  /// Force a soft card entrance after travel (even if theme.cardMotion is none).
  bool _revealCard = false;

  /// Last painted hole (overlay-local), used as morph origin on the next step.
  _SpotlightGeometry? _lastGeometry;

  /// One-shot morph begin when revealing a hole after travel.
  _SpotlightGeometry? _morphFrom;
  bool _morphConsumeScheduled = false;

  /// Coalesce scroll-driven rebuilds to at most one [setState] per frame.
  bool _scrollFrameScheduled = false;

  /// Avoid stacking recover callbacks while the anchor is missing.
  bool _recoverScheduled = false;

  /// Time on the visible step, reported with [OvermarkEventType.actionCompleted].
  final Stopwatch _stepClock = Stopwatch();

  /// Last value sent to [OvermarkOverlay.onBlockSemanticsChanged].
  bool? _blockingSemantics;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    final controller = widget.controller;
    if (controller != null) attachOvermarkController(controller, this);
    OvermarkAnchorRegistry.instance.addTapListener(_onAnchorTapped);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onStepShown();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant OvermarkOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.theme.spotlightPulse != widget.theme.spotlightPulse ||
        oldWidget.theme.spotlightPulseDuration !=
            widget.theme.spotlightPulseDuration) {
      _syncPulse();
    }
  }

  @override
  void dispose() {
    _closed = true;
    _unwatchInput();
    OvermarkAnchorRegistry.instance.removeTapListener(_onAnchorTapped);
    WidgetsBinding.instance.removeObserver(this);
    _pulse?.dispose();
    _pulse = null;
    _position?.removeListener(_handleScroll);
    _position?.isScrollingNotifier.removeListener(_handleScrollingChanged);
    final controller = widget.controller;
    if (controller != null) detachOvermarkController(controller, this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (mounted) setState(() {});
  }

  void _syncPulse() {
    final disable = MediaQuery.disableAnimationsOf(context);
    final want = widget.theme.spotlightPulse && !disable;
    final duration = widget.theme.spotlightPulseDuration;
    if (want) {
      if (_pulse == null) {
        _pulse = AnimationController(vsync: this, duration: duration)
          ..repeat(reverse: true);
      } else {
        if (_pulse!.duration != duration) {
          _pulse!.duration = duration;
        }
        if (!_pulse!.isAnimating) {
          _pulse!.repeat(reverse: true);
        }
      }
    } else if (_pulse != null) {
      _pulse!.dispose();
      _pulse = null;
    }
  }

  @override
  int get index => _index;

  @override
  int get stepCount => widget.steps.length;

  @override
  bool get isAwaitingAction => _isAwaitingAction;

  bool get _isAwaitingAction {
    final step = widget.steps[_index];
    return step.gate != OvermarkStepGate.none &&
        _actionArmed &&
        !_actionCompleted;
  }

  /// Whether Back can leave the current step: not below [lowestIndex], and
  /// not from a step that opened its page (the earlier steps are on the page
  /// underneath).
  bool get _canGoBack =>
      _index > widget.lowestIndex && widget.steps[_index].navigate == null;

  /// Input steps keep the field reachable for the whole step, also after
  /// the text is accepted, so the user can go on typing or move the caret.
  bool get _isInputStep => widget.steps[_index].gate == OvermarkStepGate.input;

  bool get _isWhisper =>
      widget.config.pointerMode == OvermarkPointerMode.whisper;

  @override
  void next() {
    if (_isAwaitingAction) return;
    overmarkHaptic(widget.config.haptics);
    unawaited(_go(1));
  }

  @override
  void previous() {
    if (!_canGoBack) return;
    overmarkHaptic(widget.config.haptics);
    unawaited(_go(-1));
  }

  @override
  void finish() => _close(OvermarkOutcome.completed);

  @override
  void skip() => _close(OvermarkOutcome.skipped);

  @override
  void completeAction() {
    if (_closed || !_isAwaitingAction) return;
    overmarkHaptic(widget.config.haptics);
    _actionCompleted = true;
    _emit(OvermarkEventType.actionCompleted, elapsed: _stepClock.elapsed);
    if (!_actionNotified) {
      _actionNotified = true;
      widget.onActionCompleted?.call();
    }
    unawaited(_go(1));
  }

  /// An [OvermarkAnchor] was tapped; finish the action step it belongs to.
  void _onAnchorTapped(String id) {
    if (_closed || !_isAwaitingAction) return;
    final OvermarkStep step = widget.steps[_index];
    // Tapping a text field focuses it; typing is what an input step waits on.
    if (step.gate != OvermarkStepGate.action || step.anchorId != id) return;
    completeAction();
  }

  /// The text field controller an input step currently listens to.
  TextEditingController? _input;

  void _watchInput() {
    final OvermarkStep step = widget.steps[_index];
    final TextEditingController? controller =
        step.gate == OvermarkStepGate.input ? step.inputController : null;
    if (identical(controller, _input)) return;
    _input?.removeListener(_onInputChanged);
    _input = controller;
    _input?.addListener(_onInputChanged);
  }

  void _unwatchInput() {
    _input?.removeListener(_onInputChanged);
    _input = null;
  }

  /// An input step is done once its text passes [OvermarkStep.inputComplete];
  /// the Next button then appears. The tour does not move on by itself, so
  /// the user can finish typing.
  void _onInputChanged() {
    if (_closed || !_isAwaitingAction) return;
    final OvermarkStep step = widget.steps[_index];
    final TextEditingController? controller = step.inputController;
    if (step.gate != OvermarkStepGate.input || controller == null) return;
    final bool Function(String text) complete =
        step.inputComplete ?? (String text) => text.trim().isNotEmpty;
    if (!complete(controller.text)) return;
    setState(() => _actionCompleted = true);
    _emit(OvermarkEventType.actionCompleted, elapsed: _stepClock.elapsed);
    if (!_actionNotified) {
      _actionNotified = true;
      widget.onActionCompleted?.call();
    }
  }

  /// Closes the keyboard when leaving an input step, so it does not cover
  /// the next hole.
  void _leaveInputStep() {
    if (widget.steps[_index].gate != OvermarkStepGate.input) return;
    _unwatchInput();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  /// Hands a step that opens another page to the route, which closes so the
  /// page can open above the app; the tour continues in a new route.
  void _navigateTo(int index) {
    if (_closed) return;
    _leaveInputStep();
    _closed = true;
    widget.onNavigate?.call(index);
  }

  void _handleScroll() {
    if (!mounted || _scrollFrameScheduled) return;
    _scrollFrameScheduled = true;
    // Scroll can fire dozens of times per frame; rebuild once when painting.
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _scrollFrameScheduled = false;
      if (mounted && !_closed) setState(() {});
    });
  }

  void _handleScrollingChanged() {
    if (!mounted) return;
    final scrolling = _position?.isScrollingNotifier.value ?? false;
    if (!scrolling) {
      // Re-evaluate docking once motion settles.
      _lockedDock = null;
    }
    // Start/stop is infrequent — rebuild immediately so dock unlock and
    // leader-line visibility update without waiting for another scroll tick.
    setState(() {});
  }

  void _close(OvermarkOutcome outcome) {
    if (_closed) return;
    _leaveInputStep();
    _closed = true;
    if (outcome == OvermarkOutcome.completed) widget.onFinish?.call();
    if (outcome == OvermarkOutcome.skipped) widget.onSkip?.call();
    widget.onClose(outcome);
  }

  Future<void> _fadeOutCard() async {
    if (!mounted || _closed) return;
    final bool disable = MediaQuery.disableAnimationsOf(context);
    if (disable) return;
    setState(() => _exiting = true);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (!mounted || _closed) return;
  }

  bool _isRectComfortable(Rect? rect) {
    if (rect == null) return false;
    final Size viewport = MediaQuery.sizeOf(context);
    return rect.top >= 48 && rect.bottom <= viewport.height - 48;
  }

  Future<void> _go(int direction) async {
    if (_closed || _navigating) return;
    _navigating = true;
    try {
      var index = _index + direction;
      if (direction > 0 && index >= widget.steps.length) {
        _close(OvermarkOutcome.completed);
        return;
      }
      if (direction < 0 && (index < widget.lowestIndex || !_canGoBack)) {
        return;
      }
      _leaveInputStep();

      while (index >= widget.lowestIndex && index < widget.steps.length) {
        if (direction > 0 && widget.steps[index].navigate != null) {
          await _fadeOutCard();
          if (_closed || !mounted) return;
          if (widget.onNavigate != null) {
            _navigateTo(index);
            return;
          }
        }
        // Exit → (optional Travel) → Reveal.
        // Purpose: spatial continuity without dragging the old hole down the list,
        // and without a floating card during scroll.
        await _fadeOutCard();
        if (_closed || !mounted) return;

        final OvermarkStep destination = widget.steps[index];
        final bool needsTravel = !_isRectComfortable(destination.resolveRect());

        _morphFrom = _lastGeometry;
        setState(() {
          _index = index;
          _exiting = false;
          _actionCompleted = false;
          _actionArmed = false;
          _lockedDock = null;
          _lockedDockStep = null;
          _awaitingAnchor = needsTravel;
          _revealCard = true;
          if (needsTravel) {
            _position?.removeListener(_handleScroll);
            _position?.isScrollingNotifier
                .removeListener(_handleScrollingChanged);
            _position = null;
          }
        });
        widget.onStepChanged?.call(_index);

        final bool ready = await waitForStepReady(
          step: destination,
          config: widget.config,
          contextOf: () => context,
          isCancelled: () => _closed || !mounted,
        );
        if (_closed || !mounted) return;

        if (ready) {
          if (!mounted) return;
          setState(() => _awaitingAnchor = false);
          _onStepShown(notify: false);
          Future<void>.delayed(const Duration(milliseconds: 240), () {
            if (mounted) setState(() => _revealCard = false);
          });
          return;
        }
        _emit(OvermarkEventType.stepUnavailable, index: index);
        // Going back never crosses a step that opened its page.
        if (direction < 0 && destination.navigate != null) break;
        index += direction;
      }

      if (direction > 0) {
        _close(OvermarkOutcome.completed);
      } else if (mounted) {
        setState(() {
          _awaitingAnchor = false;
          _exiting = false;
          _revealCard = false;
        });
      }
    } finally {
      _navigating = false;
    }
  }

  void _emit(OvermarkEventType type, {int? index, Duration? elapsed}) {
    final onEvent = widget.onEvent;
    if (onEvent == null) return;
    final i = index ?? _index;
    onEvent(
      OvermarkEvent(
        type: type,
        tourId: widget.tourId,
        stepIndex: i,
        stepId: widget.steps[i].id,
        stepCount: widget.steps.length,
        elapsed: elapsed,
      ),
    );
  }

  /// Hides the app behind the tour from screen readers, except in whisper
  /// mode and while an action step waits for the real control.
  void _syncSemanticsBlock(bool block) {
    if (_blockingSemantics == block) return;
    _blockingSemantics = block;
    final callback = widget.onBlockSemanticsChanged;
    if (callback == null) return;
    // The barrier lives in another overlay entry; update it after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_closed) callback(block);
    });
  }

  void _onStepShown({bool notify = true}) {
    if (notify) widget.onStepChanged?.call(_index);
    _stepClock
      ..reset()
      ..start();
    _emit(OvermarkEventType.stepShown);
    _attachScrollPosition();
    unawaited(_prepareStepVisuals());
  }

  void _attachScrollPosition() {
    final anchorContext = widget.steps[_index].anchorContext;
    final position = anchorContext == null
        ? null
        : Scrollable.maybeOf(anchorContext)?.position;
    if (identical(position, _position)) return;
    _position?.removeListener(_handleScroll);
    _position?.isScrollingNotifier.removeListener(_handleScrollingChanged);
    _position = position;
    _position?.addListener(_handleScroll);
    _position?.isScrollingNotifier.addListener(_handleScrollingChanged);
  }

  Future<void> _prepareStepVisuals() async {
    _actionArmed = false;
    await _ensureVisible();
    if (_closed || !mounted) return;
    // One extra frame so layout/hit regions match the settled hole.
    await WidgetsBinding.instance.endOfFrame;
    if (_closed || !mounted) return;
    if (widget.steps[_index].gate != OvermarkStepGate.none) {
      setState(() => _actionArmed = true);
      _watchInput();
      // A field that already holds acceptable text needs no typing.
      _onInputChanged();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _ensureVisible() async {
    if (!widget.config.ensureVisible || !mounted) return;
    final anchorContext = widget.steps[_index].anchorContext;
    if (anchorContext == null) return;

    final rect = widget.steps[_index].resolveRect();
    final viewport = Offset.zero & MediaQuery.sizeOf(context);
    // Prefer a settled hole before morphing — near-edge anchors still scroll.
    final bool comfortablyVisible = rect != null &&
        rect.top >= viewport.top + 48 &&
        rect.bottom <= viewport.bottom - 48;
    if (comfortablyVisible) {
      return;
    }

    final disable = MediaQuery.disableAnimationsOf(context);
    await Scrollable.ensureVisible(
      anchorContext,
      alignment: widget.config.scrollAlignment,
      duration: disable
          ? Duration.zero
          : (widget.config.scrollDuration ?? widget.config.animationDuration),
      curve: widget.config.scrollCurve ?? widget.config.animationCurve,
    );
    if (mounted) {
      _attachScrollPosition();
      setState(() {});
    }
  }

  Future<void> _recoverMissingAnchor() async {
    if (_closed || _navigating || _awaitingAnchor) return;
    final step = widget.steps[_index];
    if (step.gate != OvermarkStepGate.none) {
      _attachScrollPosition();
      await _ensureVisible();
      return;
    }
    // Non-action: skip forward like 0.1.x when the anchor vanishes.
    unawaited(_go(1));
  }

  Widget _buildAwaitingStep(BuildContext context) {
    final OvermarkTheme theme = widget.theme.resolve(context);
    final MediaQueryData media = MediaQuery.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color scrim = theme.scrimColor ?? const Color(0x9E000000);

    // Travel phase: calm scrim only. No floating card (Emil: don't invent a
    // dock that isn't spatially connected to a real target).
    return PopScope(
      canPop: widget.config.dismissible,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ColoredBox(color: scrim),
          if (widget.config.showSkip)
            Positioned(
              top: media.padding.top + 8,
              right: 16,
              child: TextButton(
                key: OvermarkKeys.skip,
                onPressed: skip,
                style: TextButton.styleFrom(
                  foregroundColor:
                      theme.skipStyle?.color ?? colors.onSurface.withAlpha(200),
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  widget.labels.skip,
                  style: theme.skipStyle,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Rect _spotlightRect(Rect anchor, EdgeInsets padding) {
    return Rect.fromLTRB(
      anchor.left - padding.left,
      anchor.top - padding.top,
      anchor.right + padding.right,
      anchor.bottom + padding.bottom,
    );
  }

  Rect _toOverlayLocal(Rect globalRect, RenderObject? overlayBox) {
    if (overlayBox is RenderBox && overlayBox.hasSize) {
      return overlayBox.globalToLocal(globalRect.topLeft) & globalRect.size;
    }
    return globalRect;
  }

  /// Square the hole for [OvermarkShape.circle] so morph size matches the
  /// painted circle (inscribed), instead of lerping a wide rect then popping
  /// into a huge oval.
  Rect _normalizeHoleShape(Rect rect, OvermarkShape shape) {
    if (shape != OvermarkShape.circle) return rect;
    final double side = math.min(rect.width, rect.height);
    return Rect.fromCenter(
      center: rect.center,
      width: side,
      height: side,
    );
  }

  List<SpotlightSecondaryHole> _resolveSecondaryHoles(
    OvermarkStep step,
    OvermarkTheme theme,
    RenderObject? overlayBox,
  ) {
    if (step.secondaryFocus.isEmpty) {
      return const <SpotlightSecondaryHole>[];
    }
    final holes = <SpotlightSecondaryHole>[];
    final ancestor =
        overlayBox is RenderBox && overlayBox.hasSize ? overlayBox : null;
    for (final focus in step.secondaryFocus) {
      final local = focus.resolveRect(ancestor: ancestor);
      if (local == null) continue;
      final padding = focus.padding ?? theme.spotlightPadding;
      holes.add(
        SpotlightSecondaryHole(
          rect: _spotlightRect(local, padding),
          shape: focus.shape ?? OvermarkShape.rrect,
          radius: focus.radius ?? theme.spotlightRadius,
        ),
      );
    }
    return holes;
  }

  Widget _cardWithMotion(
    Widget card,
    OvermarkTheme theme,
    bool disableAnimations,
  ) {
    final keyed = KeyedSubtree(
      key: ValueKey<int>(_index),
      child: card,
    );
    // After travel, always give the card a soft entrance (never appear from nothing).
    final OvermarkCardMotion motion =
        _revealCard && theme.cardMotion == OvermarkCardMotion.none
            ? OvermarkCardMotion.fadeSlide
            : theme.cardMotion;
    if (motion == OvermarkCardMotion.none) {
      return keyed;
    }

    final duration = disableAnimations
        ? Duration.zero
        : (widget.config.cardMotionDuration ??
            const Duration(milliseconds: 200));
    final curve =
        widget.config.cardMotionCurve ?? const Cubic(0.23, 1.0, 0.32, 1.0);

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: curve,
      switchOutCurve: curve,
      transitionBuilder: (child, animation) {
        return _cardTransition(child, animation, motion, theme);
      },
      child: keyed,
    );
  }

  Widget _cardTransition(
    Widget child,
    Animation<double> animation,
    OvermarkCardMotion motion,
    OvermarkTheme theme,
  ) {
    switch (motion) {
      case OvermarkCardMotion.none:
        return child;
      case OvermarkCardMotion.fade:
        return FadeTransition(opacity: animation, child: child);
      case OvermarkCardMotion.fadeSlide:
        return FadeTransition(
          opacity: animation,
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              final t = 1.0 - animation.value;
              return Transform.translate(
                offset: Offset(
                  theme.cardMotionOffset.dx * t,
                  theme.cardMotionOffset.dy * t,
                ),
                child: child,
              );
            },
            child: child,
          ),
        );
      case OvermarkCardMotion.fadeScale:
        final begin =
            theme.cardMotionScaleBegin <= 0 ? 0.96 : theme.cardMotionScaleBegin;
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: begin, end: 1).animate(animation),
            child: child,
          ),
        );
    }
  }

  Widget _missingAnchorScrim() {
    if (_isWhisper) {
      final resolved = widget.theme.resolve(context);
      final base = resolved.scrimColor ?? const Color(0x33000000);
      final alpha = (base.a * 255.0).round().clamp(0, 255);
      final light = base.withAlpha(math.min(alpha, 0x33));
      return IgnorePointer(
        child: ColoredBox(color: light),
      );
    }
    return const ColoredBox(color: Color(0x99000000));
  }

  @override
  Widget build(BuildContext context) {
    _syncSemanticsBlock(!_isWhisper && !_isAwaitingAction && !_isInputStep);
    // Names the tour for screen readers and keeps their focus inside it.
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: widget.labels.tour,
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final step = widget.steps[_index];
    final rect = step.resolveRect();

    // Intentional in-between state: new step card, no hole chasing the old row.
    if (_awaitingAnchor) {
      return _buildAwaitingStep(context);
    }

    if (rect == null) {
      if (!_recoverScheduled) {
        _recoverScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _recoverScheduled = false;
          if (mounted) unawaited(_recoverMissingAnchor());
        });
      }
      // Keep the previous frame's overlay structure minimal while recovering.
      return PopScope(
        canPop: widget.config.dismissible,
        child: _missingAnchorScrim(),
      );
    }

    final theme = widget.theme.resolve(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final padding = step.padding ?? theme.spotlightPadding;
    final globalSpotlight = _spotlightRect(rect, padding);
    final overlayBox = context.findRenderObject();
    final spotlight = _normalizeHoleShape(
      _toOverlayLocal(globalSpotlight, overlayBox),
      step.shape ?? OvermarkShape.rrect,
    );
    final shape = step.shape ?? OvermarkShape.rrect;
    final radius = step.radius ?? theme.spotlightRadius;
    final geometry = _SpotlightGeometry(
      rect: spotlight,
      shape: shape,
      radius: radius,
    );

    // Keep morph origin for any rebuilds in this frame; clear once after paint.
    final _SpotlightGeometry? revealFrom = _morphFrom;
    if (revealFrom != null && !_morphConsumeScheduled) {
      _morphConsumeScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _morphConsumeScheduled = false;
        if (mounted) _morphFrom = null;
      });
    }
    _lastGeometry = geometry;

    final secondaryHoles = _resolveSecondaryHoles(step, theme, overlayBox);
    final awaiting = _isAwaitingAction;
    final isWhisper = _isWhisper;
    // Action pass-through on the primary hole only in modal mode.
    final passThroughHole = !isWhisper && (awaiting || _isInputStep);

    final isScrolling = _position?.isScrollingNotifier.value ?? false;
    // Scroll-follow snaps; step-to-step morph stays animated (center+size lerp).
    final duration = disableAnimations || isScrolling
        ? Duration.zero
        : widget.config.animationDuration;

    final details = OvermarkStepDetails(
      step: step,
      index: _index,
      stepCount: widget.steps.length,
      anchorRect: globalSpotlight,
      gate: step.gate,
      isAwaitingAction: awaiting,
      next: next,
      previous: previous,
      skip: skip,
      completeAction: completeAction,
      canGoBack: _canGoBack,
    );

    final card = step.cardBuilder?.call(context, details) ??
        OvermarkCard(
          details: details,
          theme: theme,
          labels: widget.labels,
          config: widget.config,
        );
    final cardChild = AnimatedOpacity(
      opacity: _exiting ? 0 : 1,
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 150),
      curve: const Cubic(0.23, 1.0, 0.32, 1.0),
      child: _cardWithMotion(card, theme, disableAnimations),
    );

    final media = MediaQuery.of(context);
    final pulse = _pulse;

    return PopScope(
      canPop: widget.config.dismissible,
      child: TweenAnimationBuilder<_SpotlightGeometry>(
        key: ValueKey<int>(_index),
        tween: _SpotlightGeometryTween(
          begin: revealFrom,
          end: geometry,
        ),
        duration: duration,
        curve: widget.config.animationCurve,
        builder: (context, animatedGeometry, child) {
          final hole = animatedGeometry.rect;
          final paintShape = animatedGeometry.shape;
          final paintRadius = animatedGeometry.radius;

          Widget paintLayer({required double pulseScale}) {
            return RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: SpotlightPainter(
                    hole: hole,
                    shape: paintShape,
                    radius: paintRadius,
                    scrimColor: theme.scrimColor!,
                    borderColor: theme.spotlightBorderColor!,
                    borderWidth: theme.spotlightBorderWidth,
                    rimBlur: theme.spotlightRimBlur,
                    rimColor: theme.spotlightRimColor,
                    glowBlur: theme.spotlightGlowBlur,
                    glowColor: theme.spotlightGlowColor,
                    pulseScale: pulseScale,
                    secondaryHoles: secondaryHoles,
                    secondaryHoleStrength: theme.secondaryHoleStrength,
                  ),
                ),
              ),
            );
          }

          Widget spotlightLayer;
          if (pulse != null && !isScrolling) {
            spotlightLayer = AnimatedBuilder(
              animation: pulse,
              builder: (context, _) {
                final scale = 1.0 + theme.spotlightPulseAmplitude * pulse.value;
                return paintLayer(pulseScale: scale);
              },
            );
          } else {
            spotlightLayer = paintLayer(pulseScale: 1);
          }

          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              spotlightLayer,
              if (!isWhisper)
                Positioned.fill(
                  child: _HoleBarrier(
                    hole: hole,
                    passThroughHole: passThroughHole,
                    // On an input step a tap beside the field must not skip
                    // ahead while the user is typing.
                    onBarrierTap: !awaiting &&
                            !_isInputStep &&
                            widget.config.advanceOnBarrierTap
                        ? next
                        : null,
                  ),
                ),
              if (theme.tapHint &&
                  awaiting &&
                  step.gate == OvermarkStepGate.action &&
                  !isScrolling)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: _TapHint(
                        key: OvermarkKeys.tapHint,
                        hole: hole,
                        color: theme.tapHintColor!,
                        size: theme.tapHintSize,
                        animate: !disableAnimations,
                      ),
                    ),
                  ),
                ),
              if (theme.showLeaderLine && !isScrolling)
                Positioned.fill(
                  child: RepaintBoundary(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _LeaderLinePainter(
                          hole: hole,
                          cardKey: _cardKey,
                          overlayBox:
                              overlayBox is RenderBox && overlayBox.attached
                                  ? overlayBox
                                  : null,
                          color: theme.leaderLineColor!,
                          strokeWidth: theme.leaderLineWidth,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomSingleChildLayout(
                    delegate: _CardLayoutDelegate(
                      hole: spotlight,
                      margin: theme.cardMargin,
                      gap: theme.cardGap,
                      viewPadding: media.padding,
                      viewInsets: media.viewInsets,
                      placement: widget.config.placement,
                      textDirection: Directionality.of(context),
                      requireNoOverlap: step.gate != OvermarkStepGate.none,
                      lockedSide:
                          (_lockedDockStep == _index) ? _lockedDock : null,
                      onSideChosen: (side) {
                        if (isScrolling) {
                          _lockedDock = side;
                          _lockedDockStep = _index;
                        } else if (_lockedDockStep != _index) {
                          _lockedDock = side;
                          _lockedDockStep = _index;
                        }
                      },
                    ),
                    child: KeyedSubtree(
                      key: _cardKey,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: cardChild,
      ),
    );
  }

  final GlobalKey _cardKey = GlobalKey();
}

/// Spotlight hole geometry used for interruptible morphing between steps.
class _SpotlightGeometry {
  const _SpotlightGeometry({
    required this.rect,
    required this.shape,
    required this.radius,
  });

  final Rect rect;
  final OvermarkShape shape;
  final double radius;

  /// Corner radius used for rrect-unified morph (circle → side / 2).
  double get effectiveCornerRadius {
    if (shape == OvermarkShape.circle) {
      return rect.shortestSide / 2;
    }
    return radius;
  }

  static _SpotlightGeometry lerp(
    _SpotlightGeometry a,
    _SpotlightGeometry b,
    double t,
  ) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    // Center + size lerp (not Rect.lerp corners). Pin ↔ row grows/shrinks
    // evenly instead of stretching from one side.
    final Offset center = Offset.lerp(a.rect.center, b.rect.center, t)!;
    final double width = lerpDouble(a.rect.width, b.rect.width, t)!;
    final double height = lerpDouble(a.rect.height, b.rect.height, t)!;
    final Rect rect = Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );
    final radius = lerpDouble(
      a.effectiveCornerRadius,
      b.effectiveCornerRadius,
      t,
    )!;
    // Unify on rrect while morphing so corner radius can interpolate.
    return _SpotlightGeometry(
      rect: rect,
      shape: OvermarkShape.rrect,
      radius: radius,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is _SpotlightGeometry &&
        other.rect == rect &&
        other.shape == shape &&
        other.radius == radius;
  }

  @override
  int get hashCode => Object.hash(rect, shape, radius);
}

class _SpotlightGeometryTween extends Tween<_SpotlightGeometry> {
  _SpotlightGeometryTween({super.begin, super.end});

  @override
  _SpotlightGeometry lerp(double t) {
    final b = end;
    if (b == null) {
      throw StateError('_SpotlightGeometryTween.end must not be null');
    }
    final a = begin;
    if (a == null) return b;
    return _SpotlightGeometry.lerp(a, b, t);
  }
}

/// Absorbs pointers everywhere except an optional pass-through [hole].
class _HoleBarrier extends SingleChildRenderObjectWidget {
  const _HoleBarrier({
    required this.hole,
    required this.passThroughHole,
    this.onBarrierTap,
  }) : super(child: const SizedBox.expand());

  final Rect hole;
  final bool passThroughHole;
  final VoidCallback? onBarrierTap;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderHoleBarrier(
      hole: hole,
      passThroughHole: passThroughHole,
      onBarrierTap: onBarrierTap,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHoleBarrier renderObject,
  ) {
    renderObject
      ..hole = hole
      ..passThroughHole = passThroughHole
      ..onBarrierTap = onBarrierTap;
  }
}

class _RenderHoleBarrier extends RenderProxyBox {
  _RenderHoleBarrier({
    required Rect hole,
    required bool passThroughHole,
    VoidCallback? onBarrierTap,
  })  : _hole = hole,
        _passThroughHole = passThroughHole,
        _onBarrierTap = onBarrierTap;

  Rect _hole;
  Rect get hole => _hole;
  set hole(Rect value) {
    if (_hole == value) return;
    _hole = value;
    markNeedsPaint();
  }

  bool _passThroughHole;
  bool get passThroughHole => _passThroughHole;
  set passThroughHole(bool value) {
    if (_passThroughHole == value) return;
    _passThroughHole = value;
  }

  VoidCallback? _onBarrierTap;
  set onBarrierTap(VoidCallback? value) => _onBarrierTap = value;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (_passThroughHole && _hole.contains(position)) {
      return false;
    }
    if (size.contains(position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }

  @override
  void handleEvent(PointerEvent event, covariant HitTestEntry entry) {
    if (event is PointerUpEvent && _onBarrierTap != null) {
      if (!_passThroughHole || !_hole.contains(event.localPosition)) {
        _onBarrierTap!();
      }
    }
  }
}

enum _DockSide { above, below, start, end }

class _CardLayoutDelegate extends SingleChildLayoutDelegate {
  _CardLayoutDelegate({
    required this.hole,
    required this.margin,
    required this.gap,
    required this.viewPadding,
    required this.viewInsets,
    required this.placement,
    required this.textDirection,
    required this.requireNoOverlap,
    required this.lockedSide,
    required this.onSideChosen,
  });

  final Rect hole;
  final EdgeInsets margin;
  final double gap;
  final EdgeInsets viewPadding;
  final EdgeInsets viewInsets;
  final OvermarkCardPlacement placement;
  final TextDirection textDirection;
  final bool requireNoOverlap;
  final _DockSide? lockedSide;
  final ValueChanged<_DockSide> onSideChosen;

  EdgeInsets get _safe {
    return EdgeInsets.only(
      left: math.max(viewPadding.left, viewInsets.left) + margin.left,
      top: math.max(viewPadding.top, viewInsets.top) + margin.top,
      right: math.max(viewPadding.right, viewInsets.right) + margin.right,
      bottom: math.max(viewPadding.bottom, viewInsets.bottom) + margin.bottom,
    );
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final safe = _safe;
    final width = (constraints.maxWidth - safe.horizontal).clamp(
      0.0,
      constraints.maxWidth,
    );
    final maxHeight = (constraints.maxHeight - safe.vertical).clamp(
      0.0,
      constraints.maxHeight,
    );
    return BoxConstraints(
      minWidth: 0,
      maxWidth: width,
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final safe = _safe;
    final minX = safe.left;
    final maxX = size.width - safe.right - childSize.width;
    final minY = safe.top;
    final maxY = size.height - safe.bottom - childSize.height;
    final clampedMaxX = maxX < minX ? minX : maxX;
    final clampedMaxY = maxY < minY ? minY : maxY;

    Offset place(_DockSide side) {
      switch (side) {
        case _DockSide.below:
          return Offset(
            _centerX(minX, clampedMaxX, childSize.width),
            (hole.bottom + gap).clamp(minY, clampedMaxY),
          );
        case _DockSide.above:
          return Offset(
            _centerX(minX, clampedMaxX, childSize.width),
            (hole.top - gap - childSize.height).clamp(minY, clampedMaxY),
          );
        case _DockSide.start:
          final isRtl = textDirection == TextDirection.rtl;
          final x =
              isRtl ? hole.right + gap : hole.left - gap - childSize.width;
          return Offset(
            x.clamp(minX, clampedMaxX),
            _centerY(minY, clampedMaxY, childSize.height),
          );
        case _DockSide.end:
          final isRtl = textDirection == TextDirection.rtl;
          final x =
              isRtl ? hole.left - gap - childSize.width : hole.right + gap;
          return Offset(
            x.clamp(minX, clampedMaxX),
            _centerY(minY, clampedMaxY, childSize.height),
          );
      }
    }

    double overlapArea(Offset origin) {
      final card = origin & childSize;
      final overlap = card.intersect(hole);
      if (overlap.isEmpty) return 0;
      return overlap.width * overlap.height;
    }

    double score(_DockSide side, Offset origin) {
      final overlap = overlapArea(origin);
      if (requireNoOverlap && overlap > 0) {
        return -1e9 + (-overlap);
      }
      // Prefer more free room on that side.
      final room = switch (side) {
        _DockSide.below => size.height - hole.bottom - safe.bottom,
        _DockSide.above => hole.top - safe.top,
        _DockSide.start => textDirection == TextDirection.rtl
            ? size.width - hole.right - safe.right
            : hole.left - safe.left,
        _DockSide.end => textDirection == TextDirection.rtl
            ? hole.left - safe.left
            : size.width - hole.right - safe.right,
      };
      return room - overlap * 4;
    }

    List<_DockSide> candidates;
    switch (placement) {
      case OvermarkCardPlacement.above:
        candidates = <_DockSide>[_DockSide.above, _DockSide.below];
      case OvermarkCardPlacement.below:
        candidates = <_DockSide>[_DockSide.below, _DockSide.above];
      case OvermarkCardPlacement.start:
        candidates = <_DockSide>[
          _DockSide.start,
          _DockSide.end,
          _DockSide.below,
          _DockSide.above,
        ];
      case OvermarkCardPlacement.end:
        candidates = <_DockSide>[
          _DockSide.end,
          _DockSide.start,
          _DockSide.below,
          _DockSide.above,
        ];
      case OvermarkCardPlacement.auto:
        candidates = <_DockSide>[
          _DockSide.below,
          _DockSide.above,
          _DockSide.end,
          _DockSide.start,
        ];
    }

    if (lockedSide != null && candidates.contains(lockedSide)) {
      final locked = place(lockedSide!);
      if (!requireNoOverlap || overlapArea(locked) == 0) {
        onSideChosen(lockedSide!);
        return locked;
      }
    }

    _DockSide best = candidates.first;
    Offset bestOrigin = place(best);
    var bestScore = score(best, bestOrigin);

    for (final side in candidates.skip(1)) {
      final origin = place(side);
      final s = score(side, origin);
      if (s > bestScore) {
        best = side;
        bestOrigin = origin;
        bestScore = s;
      }
    }

    // If still overlapping on an action step, nudge away from the hole.
    if (requireNoOverlap && overlapArea(bestOrigin) > 0) {
      bestOrigin = _nudgeOffHole(
        bestOrigin,
        childSize,
        minX,
        clampedMaxX,
        minY,
        clampedMaxY,
      );
    }

    onSideChosen(best);
    return bestOrigin;
  }

  Offset _nudgeOffHole(
    Offset origin,
    Size childSize,
    double minX,
    double maxX,
    double minY,
    double maxY,
  ) {
    var result = origin;
    final card = result & childSize;
    if (!card.overlaps(hole)) return result;

    // Push vertically first.
    if (card.center.dy >= hole.center.dy) {
      result = Offset(result.dx, (hole.bottom + gap).clamp(minY, maxY));
    } else {
      result = Offset(
        result.dx,
        (hole.top - gap - childSize.height).clamp(minY, maxY),
      );
    }
    if (!(result & childSize).overlaps(hole)) return result;

    // Then horizontally.
    if (card.center.dx >= hole.center.dx) {
      result = Offset((hole.right + gap).clamp(minX, maxX), result.dy);
    } else {
      result = Offset(
        (hole.left - gap - childSize.width).clamp(minX, maxX),
        result.dy,
      );
    }
    return result;
  }

  double _centerX(double minX, double maxX, double width) {
    final ideal = hole.center.dx - width / 2;
    return ideal.clamp(minX, maxX);
  }

  double _centerY(double minY, double maxY, double height) {
    final ideal = hole.center.dy - height / 2;
    return ideal.clamp(minY, maxY);
  }

  @override
  bool shouldRelayout(_CardLayoutDelegate oldDelegate) {
    return oldDelegate.hole != hole ||
        oldDelegate.margin != margin ||
        oldDelegate.gap != gap ||
        oldDelegate.viewPadding != viewPadding ||
        oldDelegate.viewInsets != viewInsets ||
        oldDelegate.placement != placement ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.requireNoOverlap != requireNoOverlap ||
        oldDelegate.lockedSide != lockedSide;
  }
}

class _LeaderLinePainter extends CustomPainter {
  _LeaderLinePainter({
    required this.hole,
    required this.cardKey,
    required this.overlayBox,
    required this.color,
    required this.strokeWidth,
  });

  final Rect hole;
  final GlobalKey cardKey;
  final RenderBox? overlayBox;
  final Color color;
  final double strokeWidth;

  static bool _isDescendantOf(RenderObject child, RenderObject ancestor) {
    RenderObject? node = child.parent;
    while (node != null) {
      if (identical(node, ancestor)) return true;
      node = node.parent;
    }
    return false;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final BuildContext? cardContext = cardKey.currentContext;
    if (cardContext == null) return;
    final RenderObject? box = cardContext.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return;

    final RenderBox? overlay = overlayBox;
    if (overlay == null || !overlay.attached || !overlay.hasSize) return;
    if (box.owner != overlay.owner) return;
    // TweenAnimationBuilder remounts can leave a frame where the card and a
    // stale overlay box are not in the same tree — never call localToGlobal then.
    if (!_isDescendantOf(box, overlay)) return;

    final Offset topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final Rect cardRect = topLeft & box.size;
    final Offset from = _edgePoint(cardRect, hole.center);
    final Offset to = _edgePoint(hole, cardRect.center);

    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(from, to, paint);

    final Offset direction = to - from;
    if (direction.distance < 1) return;
    final Offset unit = direction / direction.distance;
    final Offset normal = Offset(-unit.dy, unit.dx);
    const double head = 6.0;
    final Offset a = to - unit * head + normal * (head * 0.6);
    final Offset b = to - unit * head - normal * (head * 0.6);
    canvas.drawLine(to, a, paint);
    canvas.drawLine(to, b, paint);
  }

  Offset _edgePoint(Rect rect, Offset toward) {
    final Offset center = rect.center;
    final Offset delta = toward - center;
    if (delta.distanceSquared < 0.01) return center;
    final double scale = math.min(
      delta.dx == 0 ? double.infinity : (rect.width / 2) / delta.dx.abs(),
      delta.dy == 0 ? double.infinity : (rect.height / 2) / delta.dy.abs(),
    );
    return center + delta * scale;
  }

  @override
  bool shouldRepaint(_LeaderLinePainter oldDelegate) {
    return oldDelegate.hole != hole ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.overlayBox != overlayBox;
  }
}

/// A hand that taps the middle of an action step's hole, see
/// [OvermarkTheme.tapHint].
class _TapHint extends StatefulWidget {
  const _TapHint({
    required this.hole,
    required this.color,
    required this.size,
    required this.animate,
    super.key,
  });

  final Rect hole;
  final Color color;
  final double size;
  final bool animate;

  @override
  State<_TapHint> createState() => _TapHintState();
}

class _TapHintState extends State<_TapHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _TapHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) _sync();
  }

  void _sync() {
    if (widget.animate) {
      _tap.repeat();
    } else {
      _tap
        ..stop()
        ..value = 0.5;
    }
  }

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.size;
    // The fingertip of the glyph sits near the top middle of its box.
    final Offset tip = widget.hole.center;
    return AnimatedBuilder(
      animation: _tap,
      builder: (BuildContext context, Widget? child) {
        final double t = _tap.value;
        // 0–0.4 move in, 0.4–0.55 press, 0.55–1 lift and rest.
        final double press = t < 0.4
            ? 0
            : t < 0.55
                ? (t - 0.4) / 0.15
                : 1 - ((t - 0.55) / 0.45).clamp(0.0, 1.0);
        final double travel =
            t < 0.4 ? 1 - Curves.easeOut.transform(t / 0.4) : 0;
        final double ring = t < 0.45 ? 0 : ((t - 0.45) / 0.55).clamp(0.0, 1.0);
        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            if (ring > 0)
              Positioned(
                left: tip.dx - size * 0.5 * (0.4 + ring),
                top: tip.dy - size * 0.5 * (0.4 + ring),
                child: Container(
                  width: size * (0.4 + ring),
                  height: size * (0.4 + ring),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.color.withAlpha(
                        (200 * (1 - ring)).round(),
                      ),
                      width: 2,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: tip.dx - size * 0.42,
              top: tip.dy - size * 0.08 + travel * size * 0.5,
              child: Transform.scale(
                scale: 1 - 0.12 * press,
                alignment: Alignment.topCenter,
                child: child,
              ),
            ),
          ],
        );
      },
      child: Icon(
        Icons.touch_app_rounded,
        size: size,
        color: widget.color,
        shadows: const <Shadow>[
          Shadow(color: Color(0x66000000), blurRadius: 8),
        ],
      ),
    );
  }
}
