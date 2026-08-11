import 'package:flutter/material.dart';

import 'overmark_config.dart';
import 'overmark_controller.dart';
import 'overmark_outcome.dart';
import 'overmark_readiness.dart';
import 'overmark_route.dart';
import 'overmark_step.dart';
import 'overmark_storage.dart';
import 'overmark_theme.dart';

/// Entry point for showing a spotlight tour.
abstract final class Overmark {
  static final InMemoryOvermarkStorage _sessionStorage =
      InMemoryOvermarkStorage();

  static bool _active = false;

  /// Whether a tour is running right now.
  static bool get isShowing => _active;

  /// Runs a tour over the widgets anchored by [steps].
  ///
  /// Steps whose anchors are not yet mounted are waited on (see
  /// [OvermarkConfig.readinessTimeout]). Returns how the tour ended.
  ///
  /// ```dart
  /// await Overmark.show(
  ///   context,
  ///   steps: <OvermarkStep>[
  ///     OvermarkStep(
  ///       anchorKey: searchKey,
  ///       title: 'Find your next book',
  ///       message: 'Search by title, author, or topic.',
  ///     ),
  ///   ],
  /// );
  /// ```
  static Future<OvermarkOutcome> show(
    BuildContext context, {
    required List<OvermarkStep> steps,
    OvermarkTheme theme = const OvermarkTheme(),
    OvermarkLabels labels = const OvermarkLabels(),
    OvermarkConfig config = const OvermarkConfig(),
    OvermarkController? controller,
    ValueChanged<int>? onStepChanged,
    VoidCallback? onSkip,
    VoidCallback? onFinish,
    VoidCallback? onActionCompleted,
    RouteSettings? routeSettings,
  }) async {
    if (_active) return OvermarkOutcome.notShown;
    if (steps.isEmpty || !context.mounted) return OvermarkOutcome.notShown;

    var cancelled = false;
    final firstIndex = await findReadyStepIndex(
      steps: steps,
      config: config,
      context: context,
      isCancelled: () => cancelled || !context.mounted,
      from: 0,
      direction: 1,
    );
    if (firstIndex == null || !context.mounted) {
      return OvermarkOutcome.notShown;
    }

    _active = true;
    try {
      final outcome = await Navigator.of(
        context,
        rootNavigator: config.useRootNavigator,
      ).push<OvermarkOutcome>(
        OvermarkRoute(
          steps: steps,
          initialIndex: firstIndex,
          theme: theme,
          labels: labels,
          config: config,
          tourController: controller,
          onStepChanged: onStepChanged,
          onSkip: onSkip,
          onFinish: onFinish,
          onActionCompleted: onActionCompleted,
          settings: routeSettings,
        ),
      );
      return outcome ?? OvermarkOutcome.dismissed;
    } finally {
      cancelled = true;
      _active = false;
    }
  }

  /// Runs a tour only the first time [tourId] is requested.
  ///
  /// Without a [storage] the tour runs once per app launch. Pass your own
  /// [OvermarkStorage] backed by `shared_preferences` or similar to make it
  /// once per install.
  ///
  /// [markPolicy] controls when the tour is recorded as shown. The default
  /// [OvermarkMarkPolicy.onStart] marks after the first step is ready, just
  /// before the route is pushed.
  static Future<OvermarkOutcome> showOnce(
    BuildContext context, {
    required String tourId,
    required List<OvermarkStep> steps,
    OvermarkStorage? storage,
    OvermarkMarkPolicy markPolicy = OvermarkMarkPolicy.onStart,
    OvermarkTheme theme = const OvermarkTheme(),
    OvermarkLabels labels = const OvermarkLabels(),
    OvermarkConfig config = const OvermarkConfig(),
    OvermarkController? controller,
    ValueChanged<int>? onStepChanged,
    VoidCallback? onSkip,
    VoidCallback? onFinish,
    RouteSettings? routeSettings,
  }) async {
    final store = storage ?? _sessionStorage;
    if (_active || await store.hasShown(tourId)) {
      return OvermarkOutcome.notShown;
    }
    if (!context.mounted) return OvermarkOutcome.notShown;
    if (steps.isEmpty) return OvermarkOutcome.notShown;

    var cancelled = false;
    final firstIndex = await findReadyStepIndex(
      steps: steps,
      config: config,
      context: context,
      isCancelled: () => cancelled || !context.mounted,
      from: 0,
      direction: 1,
    );
    if (firstIndex == null || !context.mounted) {
      return OvermarkOutcome.notShown;
    }

    var marked = false;
    Future<void> mark() async {
      if (marked) return;
      marked = true;
      await store.markShown(tourId);
    }

    if (markPolicy == OvermarkMarkPolicy.onStart) {
      await mark();
      if (!context.mounted) return OvermarkOutcome.notShown;
    }

    var actionMarked = false;
    _active = true;
    try {
      final outcome = await Navigator.of(
        context,
        rootNavigator: config.useRootNavigator,
      ).push<OvermarkOutcome>(
        OvermarkRoute(
          steps: steps,
          initialIndex: firstIndex,
          theme: theme,
          labels: labels,
          config: config,
          tourController: controller,
          onStepChanged: onStepChanged,
          onSkip: onSkip,
          onFinish: onFinish,
          onActionCompleted: markPolicy == OvermarkMarkPolicy.onAction
              ? () {
                  if (!actionMarked) {
                    actionMarked = true;
                    store.markShown(tourId);
                  }
                }
              : null,
          settings: routeSettings,
        ),
      );
      final resolved = outcome ?? OvermarkOutcome.dismissed;

      if (markPolicy == OvermarkMarkPolicy.onComplete &&
          resolved == OvermarkOutcome.completed) {
        await mark();
      } else if (markPolicy == OvermarkMarkPolicy.onAction) {
        final hasActionStep = steps.any(
          (OvermarkStep step) => step.gate == OvermarkStepGate.action,
        );
        if (!hasActionStep && resolved == OvermarkOutcome.completed) {
          await mark();
        }
      }

      return resolved;
    } finally {
      cancelled = true;
      _active = false;
    }
  }
}
