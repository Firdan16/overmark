import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'overmark_config.dart';
import 'overmark_step.dart';

/// Waits until [step]'s anchor is laid out, running [OvermarkStep.prepare]
/// first, and [OvermarkStep.navigate] before that when [runNavigate] is true.
///
/// [contextOf] is asked for a live context each time one is needed, because
/// a step that navigates can unmount the context the tour started from.
///
/// Returns `true` when ready, `false` on timeout / prepare failure / cancel.
Future<bool> waitForStepReady({
  required OvermarkStep step,
  required OvermarkConfig config,
  required BuildContext Function() contextOf,
  required bool Function() isCancelled,
  bool runNavigate = false,
}) async {
  bool stopped() => isCancelled() || !contextOf().mounted;
  if (stopped()) return false;

  final navigate = runNavigate ? step.navigate : null;
  if (navigate != null) {
    if (!await _runHook(navigate, contextOf(), step, 'navigate')) return false;
    if (stopped()) return false;
  }

  final prepare = step.prepare;
  if (prepare != null) {
    if (!await _runHook(prepare, contextOf(), step, 'prepare')) return false;
  }

  if (stopped()) return false;
  if (!await _waitForRect(step, config, stopped)) return false;
  // A page that was just pushed is still sliding in; wait until the anchor
  // stops moving so the spotlight does not open on its old position.
  if (navigate != null) await _waitUntilStill(step, stopped);
  return !stopped() && step.resolveRect() != null;
}

Future<bool> _runHook(
  OvermarkStepPrepare hook,
  BuildContext context,
  OvermarkStep step,
  String name,
) async {
  try {
    await hook(context);
    return true;
  } catch (error) {
    assert(() {
      // One line — full stacks look like test failures when a step is skipped.
      debugPrint(
        'Overmark: $name() failed for step '
        '"${step.title ?? step.message ?? 'untitled'}": $error',
      );
      return true;
    }());
    return false;
  }
}

Future<bool> _waitForRect(
  OvermarkStep step,
  OvermarkConfig config,
  bool Function() stopped,
) {
  if (step.resolveRect() != null) return Future<bool>.value(true);

  final timeout = step.readinessTimeout ?? config.readinessTimeout;
  final completer = Completer<bool>();
  Timer? poll;
  Timer? deadline;

  void finish(bool value) {
    poll?.cancel();
    deadline?.cancel();
    if (!completer.isCompleted) completer.complete(value);
  }

  void tick() {
    if (stopped()) {
      finish(false);
    } else if (step.resolveRect() != null) {
      finish(true);
    }
  }

  poll = Timer.periodic(config.readinessInterval, (_) => tick());
  deadline = Timer(timeout, () {
    assert(() {
      debugPrint(
        'Overmark: timed out waiting for anchor '
        '"${step.title ?? step.message ?? 'untitled'}" '
        'after ${timeout.inMilliseconds}ms',
      );
      return true;
    }());
    finish(false);
  });

  // Check once immediately in case a frame landed between prepare and now.
  tick();
  return completer.future;
}

/// Resolves once the anchor's rect is the same on two frames in a row
/// (the page transition is over), or after about two seconds of frames.
Future<void> _waitUntilStill(OvermarkStep step, bool Function() stopped) async {
  Rect? last;
  for (int frame = 0; frame < 120 && !stopped(); frame++) {
    // Frames, not timers: a page that was just pushed has not painted its
    // first transition frame yet, and polls between frames see no motion.
    await SchedulerBinding.instance.endOfFrame;
    final Rect? now = step.resolveRect();
    if (now != null && now == last) return;
    last = now;
  }
}

/// Finds the first step that becomes ready, scanning from [from] in
/// [direction]. With [runNavigate], steps that open another page do so.
///
/// [direction] is `1` for forward and `-1` for backward.
Future<int?> findReadyStepIndex({
  required List<OvermarkStep> steps,
  required OvermarkConfig config,
  required BuildContext Function() contextOf,
  required bool Function() isCancelled,
  required int from,
  required int direction,
  bool runNavigate = false,
}) async {
  assert(direction == 1 || direction == -1);
  var index = from;
  while (index >= 0 && index < steps.length) {
    if (isCancelled() || !contextOf().mounted) return null;
    final ready = await waitForStepReady(
      step: steps[index],
      config: config,
      contextOf: contextOf,
      isCancelled: isCancelled,
      runNavigate: runNavigate,
    );
    if (ready) return index;
    index += direction;
  }
  return null;
}
