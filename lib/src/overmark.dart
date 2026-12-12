import 'flutter_material.dart';

import 'overmark_announcement.dart';
import 'overmark_announcement_config.dart';
import 'overmark_announcement_route.dart';
import 'overmark_announcement_storage.dart';
import 'overmark_config.dart';
import 'overmark_controller.dart';
import 'overmark_event.dart';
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
  static final InMemoryOvermarkAnnouncementStorage _announcementSessionStorage =
      InMemoryOvermarkAnnouncementStorage();

  static bool _active = false;
  static bool _announcementActive = false;
  static final Set<String> _announcementChecks = <String>{};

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
    OvermarkEventCallback? onEvent,
    RouteSettings? routeSettings,
  }) async {
    if (_active || _announcementActive) return OvermarkOutcome.notShown;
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

    try {
      return await _run(
        context,
        steps: steps,
        firstIndex: firstIndex,
        theme: theme,
        labels: labels,
        config: config,
        controller: controller,
        onStepChanged: onStepChanged,
        onSkip: onSkip,
        onFinish: onFinish,
        onActionCompleted: onActionCompleted,
        onEvent: onEvent,
        routeSettings: routeSettings,
      );
    } finally {
      cancelled = true;
    }
  }

  /// Pushes the tour route and reports the start and end of the tour.
  static Future<OvermarkOutcome> _run(
    BuildContext context, {
    required List<OvermarkStep> steps,
    required int firstIndex,
    required OvermarkTheme theme,
    required OvermarkLabels labels,
    required OvermarkConfig config,
    required OvermarkController? controller,
    required ValueChanged<int>? onStepChanged,
    required VoidCallback? onSkip,
    required VoidCallback? onFinish,
    required VoidCallback? onActionCompleted,
    required OvermarkEventCallback? onEvent,
    required RouteSettings? routeSettings,
    String? tourId,
  }) async {
    // Readiness is awaited before this point, so a second show() may have
    // started a tour meanwhile. Check again now that no await separates the
    // check from setting the flag.
    if (_active || _announcementActive || !context.mounted) {
      return OvermarkOutcome.notShown;
    }

    var lastShown = firstIndex;
    void emit(OvermarkEvent event) {
      if (event.type == OvermarkEventType.stepShown) {
        lastShown = event.stepIndex ?? lastShown;
      }
      if (onEvent == null) return;
      // An analytics hook must never break the tour it is observing.
      try {
        onEvent(event);
      } catch (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'overmark',
            context: ErrorDescription('while delivering $event to onEvent'),
          ),
        );
      }
    }

    final clock = Stopwatch()..start();
    emit(
      OvermarkEvent(
        type: OvermarkEventType.tourStarted,
        tourId: tourId,
        stepIndex: firstIndex,
        stepId: steps[firstIndex].id,
        stepCount: steps.length,
      ),
    );

    _active = true;
    var outcome = OvermarkOutcome.dismissed;
    try {
      outcome = await Navigator.of(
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
              onEvent: emit,
              tourId: tourId,
              settings: routeSettings,
            ),
          ) ??
          OvermarkOutcome.dismissed;
      return outcome;
    } finally {
      _active = false;
      emit(
        OvermarkEvent(
          type: OvermarkEventType.tourEnded,
          tourId: tourId,
          stepIndex: lastShown,
          stepId: steps[lastShown].id,
          stepCount: steps.length,
          outcome: outcome,
          elapsed: clock.elapsed,
        ),
      );
    }
  }

  /// Shows an informational announcement as a bottom sheet.
  static Future<OvermarkAnnouncementOutcome> showAnnouncement(
    BuildContext context, {
    required OvermarkAnnouncement announcement,
    OvermarkAnnouncementConfig config = const OvermarkAnnouncementConfig(),
    RouteSettings? routeSettings,
  }) async {
    if (_active || _announcementActive || !context.mounted) {
      return OvermarkAnnouncementOutcome.notShown;
    }

    _announcementActive = true;
    try {
      final outcome = await Navigator.of(
        context,
        rootNavigator: config.useRootNavigator,
      ).push<OvermarkAnnouncementOutcome>(
        OvermarkAnnouncementRoute(
          announcement: announcement,
          config: config,
          settings: routeSettings,
        ),
      );
      return outcome ?? OvermarkAnnouncementOutcome.dismissed;
    } finally {
      _announcementActive = false;
    }
  }

  /// Shows an informational announcement only once for [announcement.id].
  static Future<OvermarkAnnouncementOutcome> showAnnouncementOnce(
    BuildContext context, {
    required OvermarkAnnouncement announcement,
    OvermarkAnnouncementStorage? storage,
    OvermarkAnnouncementConfig config = const OvermarkAnnouncementConfig(),
    RouteSettings? routeSettings,
  }) async {
    final store = storage ?? _announcementSessionStorage;
    if (_active || _announcementActive || !context.mounted) {
      return OvermarkAnnouncementOutcome.notShown;
    }
    if (!_announcementChecks.add(announcement.id)) {
      return OvermarkAnnouncementOutcome.notShown;
    }

    try {
      if (await store.hasShown(announcement.id) || !context.mounted) {
        return OvermarkAnnouncementOutcome.notShown;
      }

      final outcome = await showAnnouncement(
        context,
        announcement: announcement,
        config: config,
        routeSettings: routeSettings,
      );
      if (outcome != OvermarkAnnouncementOutcome.notShown) {
        await store.markShown(announcement.id);
      }
      return outcome;
    } finally {
      _announcementChecks.remove(announcement.id);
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
    OvermarkEventCallback? onEvent,
    RouteSettings? routeSettings,
  }) async {
    final store = storage ?? _sessionStorage;
    if (_active || _announcementActive || await store.hasShown(tourId)) {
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

    // Another tour may have started while readiness was awaited; do not mark
    // a tour as shown that cannot run.
    if (_active || _announcementActive) return OvermarkOutcome.notShown;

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
    try {
      final resolved = await _run(
        context,
        steps: steps,
        firstIndex: firstIndex,
        theme: theme,
        labels: labels,
        config: config,
        controller: controller,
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
        onEvent: onEvent,
        routeSettings: routeSettings,
        tourId: tourId,
      );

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
    }
  }
}
