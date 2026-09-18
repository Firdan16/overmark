import 'dart:async';

import 'package:flutter/widgets.dart';

import 'overmark_config.dart';
import 'overmark_step.dart';

/// Waits until [step]'s anchor is laid out, running [OvermarkStep.prepare] first.
///
/// Returns `true` when ready, `false` on timeout / prepare failure / cancel.
Future<bool> waitForStepReady({
  required OvermarkStep step,
  required OvermarkConfig config,
  required BuildContext context,
  required bool Function() isCancelled,
}) async {
  if (isCancelled() || !context.mounted) return false;

  final prepare = step.prepare;
  if (prepare != null) {
    try {
      await prepare(context);
    } catch (error, _) {
      assert(() {
        // One line — full stacks look like test failures when a step is skipped.
        debugPrint(
          'Overmark: prepare() failed for step '
          '"${step.title ?? step.message ?? 'untitled'}": $error',
        );
        return true;
      }());
      return false;
    }
  }

  if (isCancelled() || !context.mounted) return false;
  if (step.resolveRect() != null) return true;

  final timeout = step.readinessTimeout ?? config.readinessTimeout;
  final interval = config.readinessInterval;
  final completer = Completer<bool>();

  Timer? poll;
  Timer? deadline;

  void finish(bool value) {
    poll?.cancel();
    deadline?.cancel();
    if (!completer.isCompleted) completer.complete(value);
  }

  void tick() {
    if (isCancelled() || !context.mounted) {
      finish(false);
      return;
    }
    if (step.resolveRect() != null) {
      finish(true);
    }
  }

  poll = Timer.periodic(interval, (_) => tick());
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

/// Finds the first step that becomes ready, scanning from [from] in [direction].
///
/// [direction] is `1` for forward and `-1` for backward.
Future<int?> findReadyStepIndex({
  required List<OvermarkStep> steps,
  required OvermarkConfig config,
  required BuildContext context,
  required bool Function() isCancelled,
  required int from,
  required int direction,
}) async {
  assert(direction == 1 || direction == -1);
  var index = from;
  while (index >= 0 && index < steps.length) {
    if (isCancelled() || !context.mounted) return null;
    final ready = await waitForStepReady(
      step: steps[index],
      config: config,
      context: context,
      isCancelled: isCancelled,
    );
    if (ready) return index;
    index += direction;
  }
  return null;
}
