import 'dart:async';

import 'package:flutter/gestures.dart' show kTouchSlop;

import 'flutter_material.dart';
import 'overmark.dart';
import 'overmark_config.dart';
import 'overmark_outcome.dart';
import 'overmark_progress.dart';
import 'overmark_scope.dart';
import 'overmark_step.dart';
import 'overmark_storage.dart';
import 'overmark_theme.dart';

/// A pulsing dot on a feature the user has not discovered yet. Tapping the
/// dot explains the feature in a one-step whisper tip; after that, or once
/// the feature itself is used, the dot goes away for good.
///
/// ```dart
/// OvermarkBeacon(
///   id: 'export_v2',
///   title: 'Export to PDF',
///   message: 'Share your week as a one-page report.',
///   child: IconButton(icon: const Icon(Icons.ios_share), onPressed: export),
/// )
/// ```
///
/// Whether the beacon has been seen is kept in [storage], then in
/// [OvermarkScope.storage], then for this app launch only. Use a storage that
/// persists (see the `overmark_prefs` package) to keep it gone after a
/// restart. To show beacons again, forget their keys
/// (`OvermarkForgetfulStorage.forget(OvermarkBeacon.storageKey(id))`) and call
/// [refreshAll].
///
/// The dot sits inside [child]'s bounds at [alignment], so it is clipped and
/// scrolled with the child. Its tap area is [tapTargetSize] square; taps
/// elsewhere reach [child] as usual.
class OvermarkBeacon extends StatefulWidget {
  /// Puts a beacon on [child].
  const OvermarkBeacon({
    required this.id,
    required this.title,
    required this.child,
    this.message,
    this.alignment = AlignmentDirectional.topEnd,
    this.color,
    this.dotSize = 10,
    this.tapTargetSize = 32,
    this.markSeenOnChildTap = true,
    this.enabled = true,
    this.storage,
    this.theme,
    this.labels,
    this.config,
    this.onOpened,
    super.key,
  });

  /// Names this beacon in storage. Change it (`export_v3`) to show the
  /// beacon again after the feature changes.
  final String id;

  /// Headline of the tip, also read by screen readers on the dot.
  final String title;

  /// Body of the tip.
  final String? message;

  /// The feature to point at.
  final Widget child;

  /// Corner (or edge) of [child] where the dot sits.
  final AlignmentGeometry alignment;

  /// Dot colour. Defaults to the theme's primary colour.
  final Color? color;

  /// Diameter of the dot.
  final double dotSize;

  /// Side of the square around the dot that reacts to taps.
  final double tapTargetSize;

  /// Whether using [child] (a tap that is not a drag) counts as discovering
  /// the feature and retires the beacon.
  final bool markSeenOnChildTap;

  /// Whether the dot may show at all, for example only after onboarding.
  final bool enabled;

  /// Where the seen flag is kept.
  final OvermarkStorage? storage;

  /// Look of the tip. Falls back to [OvermarkScope.theme].
  final OvermarkTheme? theme;

  /// Copy of the tip and the dot's screen-reader label. Falls back to
  /// [OvermarkScope.labels].
  final OvermarkLabels? labels;

  /// Behaviour of the tip. Falls back to [OvermarkScope.config]; the pointer
  /// mode is whisper unless this says otherwise.
  final OvermarkConfig? config;

  /// Called after the tip closes, with how it ended.
  final ValueChanged<OvermarkOutcome>? onOpened;

  /// The storage key this beacon's seen flag uses.
  static String storageKey(String id) => overmarkBeaconKey(id);

  /// Makes every mounted beacon read its storage again, after its flag was
  /// forgotten somewhere else.
  static void refreshAll() => overmarkProgressEpoch.value++;

  @override
  State<OvermarkBeacon> createState() => _OvermarkBeaconState();
}

class _OvermarkBeaconState extends State<OvermarkBeacon>
    with SingleTickerProviderStateMixin {
  final GlobalKey _anchorKey = GlobalKey(debugLabel: 'OvermarkBeacon');

  /// Null until storage answers, so a seen beacon never flashes.
  bool? _seen;
  bool _opening = false;
  int _loads = 0;
  AnimationController? _pulse;
  Offset? _downAt;
  int? _pointer;

  OvermarkStorage get _store =>
      widget.storage ??
      OvermarkScope.maybeOf(context)?.storage ??
      overmarkSessionStorage;

  @override
  void initState() {
    super.initState();
    overmarkProgressEpoch.addListener(_reload);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seen == null && _loads == 0) unawaited(_load());
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant OvermarkBeacon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.storage != widget.storage) {
      unawaited(_load());
    }
    _syncPulse();
  }

  @override
  void dispose() {
    overmarkProgressEpoch.removeListener(_reload);
    _pulse?.dispose();
    super.dispose();
  }

  void _reload() => unawaited(_load());

  Future<void> _load() async {
    final int load = ++_loads;
    final bool seen =
        await _store.hasShown(OvermarkBeacon.storageKey(widget.id));
    // A newer load (id changed, refreshAll) wins over this one.
    if (!mounted || load != _loads) return;
    setState(() => _seen = seen);
    _syncPulse();
  }

  bool get _dotVisible => widget.enabled && _seen == false && !_opening;

  void _syncPulse() {
    final bool animate =
        _dotVisible && !MediaQuery.disableAnimationsOf(context);
    if (animate) {
      final AnimationController pulse = _pulse ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      );
      if (!pulse.isAnimating) pulse.repeat();
    } else {
      _pulse?.stop();
    }
  }

  Future<void> _markSeen() async {
    if (_seen == true) return;
    setState(() => _seen = true);
    _syncPulse();
    await _store.markShown(OvermarkBeacon.storageKey(widget.id));
  }

  Future<void> _open() async {
    if (!_dotVisible) return;
    final OvermarkScope? scope = OvermarkScope.maybeOf(context);
    setState(() => _opening = true);
    _syncPulse();
    final OvermarkOutcome outcome = await Overmark.show(
      context,
      theme: widget.theme,
      labels: widget.labels,
      config: widget.config ??
          (scope?.config ?? const OvermarkConfig())
              .copyWith(pointerMode: OvermarkPointerMode.whisper),
      // A tip the user asked for should not wait behind other tours.
      whenBusy: OvermarkWhenBusy.skip,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: _anchorKey,
          id: OvermarkBeacon.storageKey(widget.id),
          title: widget.title,
          message: widget.message,
        ),
      ],
    );
    if (!mounted) return;
    setState(() => _opening = false);
    if (outcome == OvermarkOutcome.notShown) {
      // Something else was showing; keep the dot so it can be tried again.
      _syncPulse();
      return;
    }
    await _markSeen();
    widget.onOpened?.call(outcome);
  }

  void _onChildDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _downAt = event.position;
  }

  void _onChildUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final Offset? start = _downAt;
    _pointer = null;
    _downAt = null;
    if (start == null || (event.position - start).distance > kTouchSlop) {
      return;
    }
    if (widget.markSeenOnChildTap && _dotVisible) unawaited(_markSeen());
  }

  void _onChildCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _downAt = null;
  }

  @override
  Widget build(BuildContext context) {
    final Widget anchored = KeyedSubtree(
      key: _anchorKey,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _onChildDown,
        onPointerUp: _onChildUp,
        onPointerCancel: _onChildCancel,
        child: widget.child,
      ),
    );
    if (!_dotVisible) {
      // Same shape as below, so the child is not re-parented when the dot
      // comes and goes.
      return Stack(clipBehavior: Clip.none, children: <Widget>[anchored]);
    }

    final OvermarkLabels labels = widget.labels ??
        OvermarkScope.maybeOf(context)?.labels ??
        const OvermarkLabels();
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        anchored,
        Positioned.fill(
          child: Align(
            alignment: widget.alignment,
            child: Semantics(
              // Its own stop, even inside a list item that would otherwise
              // merge it with the heading next to it.
              container: true,
              button: true,
              label: labels.beaconLabel(widget.title),
              onTap: _open,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _open,
                child: SizedBox.square(
                  dimension: widget.tapTargetSize,
                  child: Center(
                    child: _Dot(
                      color:
                          widget.color ?? Theme.of(context).colorScheme.primary,
                      size: widget.dotSize,
                      pulse:
                          _pulse != null && _pulse!.isAnimating ? _pulse : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.size, this.pulse});

  final Color color;
  final double size;
  final Animation<double>? pulse;

  @override
  Widget build(BuildContext context) {
    final Widget dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(color: color.withAlpha(90), blurRadius: size / 2),
        ],
      ),
    );
    final Animation<double>? animation = pulse;
    // A still ring keeps the beacon noticeable with reduced motion.
    if (animation == null) {
      return SizedBox.square(
        dimension: size * 2.4,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Container(
              width: size * 1.9,
              height: size * 1.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withAlpha(110), width: 1.5),
              ),
            ),
            dot,
          ],
        ),
      );
    }
    return SizedBox.square(
      dimension: size * 2.4,
      child: AnimatedBuilder(
        animation: animation,
        builder: (BuildContext context, Widget? child) {
          final double t = Curves.easeOut.transform(animation.value);
          return Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Container(
                width: size * (1 + 1.4 * t),
                height: size * (1 + 1.4 * t),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withAlpha((110 * (1 - t)).round()),
                ),
              ),
              child!,
            ],
          );
        },
        child: dot,
      ),
    );
  }
}
