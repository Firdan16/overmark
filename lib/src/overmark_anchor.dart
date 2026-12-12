import 'dart:async';

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/widgets.dart';

import 'overmark_progress.dart';
import 'overmark_scope.dart';
import 'overmark_step.dart';

/// Marks [child] as a tour target that steps can name by [id] instead of
/// holding a `GlobalKey`.
///
/// ```dart
/// OvermarkAnchor(
///   id: 'start',
///   child: FilledButton(onPressed: start, child: const Text('Start')),
/// )
///
/// OvermarkStep(anchorId: 'start', title: 'Start a session',
///     gate: OvermarkStepGate.action)
/// ```
///
/// When an action step ([OvermarkStepGate.action]) points at this anchor, a
/// tap on [child] completes the step on its own, so there is no need to call
/// `OvermarkController.completeAction` from the button's handler. Set
/// [completesAction] to false to keep doing that by hand, for example when
/// the action only counts after a dialog is confirmed.
///
/// Ids only need to be unique among the anchors on screen. If two mounted
/// anchors share an id, the one mounted last is used.
class OvermarkAnchor extends StatefulWidget {
  /// Registers [child] under [id] while it is mounted.
  const OvermarkAnchor({
    required this.id,
    required this.child,
    this.completesAction = true,
    this.marksUsed = false,
    super.key,
  });

  /// Name that [OvermarkStep.anchorId] and [OvermarkFocus.anchorId] refer to.
  final String id;

  /// Whether a tap on [child] completes an action step aimed at this anchor.
  final bool completesAction;

  /// Whether a tap on [child] records that the user has used this feature,
  /// under [id], in the [OvermarkScope]'s storage. Tours then leave out steps
  /// with a matching [OvermarkStep.skipIfUsed]. Defaults to false.
  final bool marksUsed;

  /// The widget to highlight.
  final Widget child;

  @override
  State<OvermarkAnchor> createState() => _OvermarkAnchorState();
}

class _OvermarkAnchorState extends State<OvermarkAnchor> {
  Offset? _downAt;
  int? _pointer;

  @override
  void initState() {
    super.initState();
    OvermarkAnchorRegistry.instance._add(widget.id, this);
  }

  @override
  void didUpdateWidget(covariant OvermarkAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      OvermarkAnchorRegistry.instance._remove(oldWidget.id, this);
      OvermarkAnchorRegistry.instance._add(widget.id, this);
    }
  }

  @override
  void dispose() {
    OvermarkAnchorRegistry.instance._remove(widget.id, this);
    super.dispose();
  }

  void _onDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _downAt = event.position;
  }

  void _onUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final Offset? start = _downAt;
    _pointer = null;
    _downAt = null;
    // A drag or scroll that starts on the anchor is not a tap.
    if (start == null || (event.position - start).distance > kTouchSlop) {
      return;
    }
    if (widget.marksUsed) unawaited(overmarkMarkUsed(context, widget.id));
    if (widget.completesAction) {
      OvermarkAnchorRegistry.instance._notifyTap(widget.id);
    }
  }

  void _onCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _downAt = null;
  }

  @override
  Widget build(BuildContext context) {
    // Translucent so the child keeps receiving every pointer as before.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: widget.child,
    );
  }
}

/// Where mounted [OvermarkAnchor]s are looked up by id.
///
/// Apps rarely need this directly; it is public so tests can check what is
/// registered.
class OvermarkAnchorRegistry {
  OvermarkAnchorRegistry._();

  /// The registry every [OvermarkAnchor] in the app registers with.
  static final OvermarkAnchorRegistry instance = OvermarkAnchorRegistry._();

  final Map<String, List<State<OvermarkAnchor>>> _anchors =
      <String, List<State<OvermarkAnchor>>>{};
  final List<ValueChanged<String>> _tapListeners = <ValueChanged<String>>[];

  /// The context of the anchor most recently mounted under [id], if any.
  BuildContext? contextOf(String id) {
    final List<State<OvermarkAnchor>>? list = _anchors[id];
    if (list == null) return null;
    for (int i = list.length - 1; i >= 0; i--) {
      final State<OvermarkAnchor> state = list[i];
      if (state.mounted) return state.context;
    }
    return null;
  }

  /// Ids with at least one mounted anchor.
  Iterable<String> get ids => _anchors.keys;

  void _add(String id, State<OvermarkAnchor> state) {
    (_anchors[id] ??= <State<OvermarkAnchor>>[]).add(state);
  }

  void _remove(String id, State<OvermarkAnchor> state) {
    final List<State<OvermarkAnchor>>? list = _anchors[id];
    if (list == null) return;
    list.remove(state);
    if (list.isEmpty) _anchors.remove(id);
  }

  /// Calls [listener] with the id of every anchor that is tapped.
  void addTapListener(ValueChanged<String> listener) {
    _tapListeners.add(listener);
  }

  /// Stops calling a listener added with [addTapListener].
  void removeTapListener(ValueChanged<String> listener) {
    _tapListeners.remove(listener);
  }

  void _notifyTap(String id) {
    for (final ValueChanged<String> listener
        in List<ValueChanged<String>>.of(_tapListeners)) {
      listener(id);
    }
  }
}
