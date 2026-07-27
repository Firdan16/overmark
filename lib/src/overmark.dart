import 'package:flutter/material.dart';

import 'overmark_config.dart';
import 'overmark_controller.dart';
import 'overmark_outcome.dart';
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
  /// Steps whose anchor is not currently laid out are dropped, and the tour is
  /// not shown at all when that leaves nothing to highlight. Returns how the
  /// tour ended.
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
    RouteSettings? routeSettings,
  }) async {
    if (_active) return OvermarkOutcome.notShown;

    final visible = <OvermarkStep>[
      for (final OvermarkStep step in steps)
        if (step.resolveRect() != null) step,
    ];
    if (visible.isEmpty || !context.mounted) return OvermarkOutcome.notShown;

    _active = true;
    try {
      final outcome = await Navigator.of(
        context,
        rootNavigator: config.useRootNavigator,
      ).push<OvermarkOutcome>(
        OvermarkRoute(
          steps: visible,
          theme: theme,
          labels: labels,
          config: config,
          tourController: controller,
          onStepChanged: onStepChanged,
          onSkip: onSkip,
          onFinish: onFinish,
          settings: routeSettings,
        ),
      );
      return outcome ?? OvermarkOutcome.dismissed;
    } finally {
      _active = false;
    }
  }

  /// Runs a tour only the first time [tourId] is requested.
  ///
  /// Without a [storage] the tour runs once per app launch. Pass your own
  /// [OvermarkStorage] backed by `shared_preferences` or similar to make it
  /// once per install.
  ///
  /// The tour is marked as shown before it is displayed, so a crash midway
  /// through never traps the user in a tour that replays on every launch.
  static Future<OvermarkOutcome> showOnce(
    BuildContext context, {
    required String tourId,
    required List<OvermarkStep> steps,
    OvermarkStorage? storage,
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

    final hasVisibleAnchor = steps.any(
      (OvermarkStep step) => step.resolveRect() != null,
    );
    if (!hasVisibleAnchor) return OvermarkOutcome.notShown;

    await store.markShown(tourId);
    if (!context.mounted) return OvermarkOutcome.notShown;

    return show(
      context,
      steps: steps,
      theme: theme,
      labels: labels,
      config: config,
      controller: controller,
      onStepChanged: onStepChanged,
      onSkip: onSkip,
      onFinish: onFinish,
      routeSettings: routeSettings,
    );
  }
}
