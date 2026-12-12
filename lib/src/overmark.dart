import 'dart:async';

import 'flutter_material.dart';

import 'overmark_announcement.dart';
import 'overmark_announcement_config.dart';
import 'overmark_announcement_route.dart';
import 'overmark_announcement_storage.dart';
import 'overmark_config.dart';
import 'overmark_controller.dart';
import 'overmark_event.dart';
import 'overmark_launcher.dart';
import 'overmark_outcome.dart';
import 'overmark_progress.dart';
import 'overmark_readiness.dart';
import 'overmark_route.dart';
import 'overmark_scope.dart';
import 'overmark_step.dart';
import 'overmark_storage.dart';
import 'overmark_theme.dart';

/// Entry point for showing a spotlight tour.
abstract final class Overmark {
  static final InMemoryOvermarkStorage _sessionStorage = overmarkSessionStorage;
  static final InMemoryOvermarkAnnouncementStorage _announcementSessionStorage =
      InMemoryOvermarkAnnouncementStorage();

  /// Whether a tour route is on screen.
  static bool _active = false;

  /// Whether a tour or announcement holds the one slot, including while it
  /// waits for its first anchor.
  static bool _slotTaken = false;
  static final List<_Waiter> _waiting = <_Waiter>[];
  static int _order = 0;

  /// Once-only ids that are queued or showing, so a duplicate call for the
  /// same id does not line up behind itself.
  static final Set<String> _claimed = <String>{};

  /// Whether a tour is running right now.
  static bool get isShowing => _active;

  /// Whether a tour or announcement is showing or about to show. Calls made
  /// while busy are skipped or queued, see [OvermarkWhenBusy].
  static bool get isBusy => _slotTaken;

  /// How many tours and announcements are waiting in line.
  static int get queueLength => _waiting.length;

  /// Drops everything waiting in line; each of those calls returns
  /// `notShown`. Whatever is on screen stays. Useful on sign-out.
  static void clearQueue() {
    final List<_Waiter> dropped = List<_Waiter>.of(_waiting);
    _waiting.clear();
    for (final _Waiter waiter in dropped) {
      waiter.completer.complete(false);
    }
  }

  /// Takes the slot, waiting in line when [whenBusy] says so. Returns false
  /// when the call should end as `notShown`.
  ///
  /// Runs synchronously up to the point the slot is taken, so two calls made
  /// in the same frame can never both get it.
  static Future<bool> _acquire(OvermarkWhenBusy whenBusy, int priority) {
    if (!_slotTaken) {
      _slotTaken = true;
      return Future<bool>.value(true);
    }
    if (whenBusy == OvermarkWhenBusy.skip) return Future<bool>.value(false);
    final _Waiter waiter = _Waiter(priority, _order++);
    _waiting
      ..add(waiter)
      ..sort(_Waiter.compare);
    return waiter.completer.future;
  }

  /// Hands the slot to the next waiter, or frees it.
  static void _release() {
    if (_waiting.isEmpty) {
      _slotTaken = false;
      return;
    }
    _waiting.removeAt(0).completer.complete(true);
  }

  static void _debugCheckLength(List<OvermarkStep> steps) {
    assert(() {
      if (steps.length > 5) {
        debugPrint(
          'Overmark: this tour has ${steps.length} steps. Tours longer than '
          '5 steps are usually skipped half way; consider splitting it, or '
          'teaching the rest with whisper tips when each feature is used.',
        );
      }
      return true;
    }());
  }

  /// Runs a tour over the widgets anchored by [steps].
  ///
  /// Steps whose anchors are not yet mounted are waited on (see
  /// [OvermarkConfig.readinessTimeout]). Returns how the tour ended.
  ///
  /// [theme], [labels], [config], and [whenBusy] fall back to the nearest
  /// [OvermarkScope], then to the package defaults. When another tour or
  /// announcement is showing, [whenBusy] decides whether this call returns
  /// `notShown` or waits its turn; [priority] orders the waiting line.
  ///
  /// ```dart
  /// await Overmark.show(
  ///   context,
  ///   steps: <OvermarkStep>[
  ///     OvermarkStep(
  ///       anchorId: 'search',
  ///       title: 'Find your next book',
  ///       message: 'Search by title, author, or topic.',
  ///     ),
  ///   ],
  /// );
  /// ```
  static Future<OvermarkOutcome> show(
    BuildContext context, {
    required List<OvermarkStep> steps,
    OvermarkTheme? theme,
    OvermarkLabels? labels,
    OvermarkConfig? config,
    OvermarkController? controller,
    ValueChanged<int>? onStepChanged,
    VoidCallback? onSkip,
    VoidCallback? onFinish,
    VoidCallback? onActionCompleted,
    OvermarkEventCallback? onEvent,
    OvermarkWhenBusy? whenBusy,
    int priority = 0,
    RouteSettings? routeSettings,
  }) async {
    if (steps.isEmpty || !context.mounted) return OvermarkOutcome.notShown;
    _debugCheckLength(steps);
    final OvermarkScope? scope = OvermarkScope.maybeOf(context);
    final OvermarkConfig resolvedConfig =
        config ?? scope?.config ?? const OvermarkConfig();

    if (!await _acquire(
      whenBusy ?? scope?.whenBusy ?? OvermarkWhenBusy.skip,
      priority,
    )) {
      return OvermarkOutcome.notShown;
    }
    var cancelled = false;
    try {
      if (!context.mounted) return OvermarkOutcome.notShown;
      final firstIndex = await findReadyStepIndex(
        steps: steps,
        config: resolvedConfig,
        context: context,
        isCancelled: () => cancelled || !context.mounted,
        from: 0,
        direction: 1,
      );
      if (firstIndex == null || !context.mounted) {
        return OvermarkOutcome.notShown;
      }

      return await _run(
        context,
        steps: steps,
        firstIndex: firstIndex,
        theme: theme ?? scope?.theme ?? const OvermarkTheme(),
        labels: labels ?? scope?.labels ?? const OvermarkLabels(),
        config: resolvedConfig,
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
      _release();
    }
  }

  /// Pushes the tour route and reports the start and end of the tour.
  ///
  /// The caller holds the slot.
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
  ///
  /// [config] and [whenBusy] fall back to the nearest [OvermarkScope]. See
  /// [show] for [whenBusy] and [priority].
  static Future<OvermarkAnnouncementOutcome> showAnnouncement(
    BuildContext context, {
    required OvermarkAnnouncement announcement,
    OvermarkAnnouncementConfig? config,
    OvermarkWhenBusy? whenBusy,
    int priority = 0,
    RouteSettings? routeSettings,
  }) async {
    if (!context.mounted) return OvermarkAnnouncementOutcome.notShown;
    final OvermarkScope? scope = OvermarkScope.maybeOf(context);
    if (!await _acquire(
      whenBusy ?? scope?.whenBusy ?? OvermarkWhenBusy.skip,
      priority,
    )) {
      return OvermarkAnnouncementOutcome.notShown;
    }
    try {
      if (!context.mounted) return OvermarkAnnouncementOutcome.notShown;
      return await _presentAnnouncement(
        context,
        announcement: announcement,
        config: config ??
            scope?.announcementConfig ??
            const OvermarkAnnouncementConfig(),
        routeSettings: routeSettings,
      );
    } finally {
      _release();
    }
  }

  /// Pushes the announcement sheet. The caller holds the slot.
  static Future<OvermarkAnnouncementOutcome> _presentAnnouncement(
    BuildContext context, {
    required OvermarkAnnouncement announcement,
    required OvermarkAnnouncementConfig config,
    required RouteSettings? routeSettings,
  }) async {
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
  }

  /// Shows an informational announcement only once for [announcement.id].
  ///
  /// [storage] falls back to [OvermarkScope.announcementStorage], then to a
  /// store that lasts for this app launch.
  static Future<OvermarkAnnouncementOutcome> showAnnouncementOnce(
    BuildContext context, {
    required OvermarkAnnouncement announcement,
    OvermarkAnnouncementStorage? storage,
    OvermarkAnnouncementConfig? config,
    OvermarkWhenBusy? whenBusy,
    int priority = 0,
    RouteSettings? routeSettings,
  }) async {
    if (!context.mounted) return OvermarkAnnouncementOutcome.notShown;
    final OvermarkScope? scope = OvermarkScope.maybeOf(context);
    final store =
        storage ?? scope?.announcementStorage ?? _announcementSessionStorage;
    final String claim = 'announcement:${announcement.id}';
    if (!_claimed.add(claim)) return OvermarkAnnouncementOutcome.notShown;

    try {
      if (await store.hasShown(announcement.id) || !context.mounted) {
        return OvermarkAnnouncementOutcome.notShown;
      }
      if (!await _acquire(
        whenBusy ?? scope?.whenBusy ?? OvermarkWhenBusy.skip,
        priority,
      )) {
        return OvermarkAnnouncementOutcome.notShown;
      }
      try {
        // It may have been shown elsewhere while this call waited in line.
        if (!context.mounted || await store.hasShown(announcement.id)) {
          return OvermarkAnnouncementOutcome.notShown;
        }
        if (!context.mounted) return OvermarkAnnouncementOutcome.notShown;
        final outcome = await _presentAnnouncement(
          context,
          announcement: announcement,
          config: config ??
              scope?.announcementConfig ??
              const OvermarkAnnouncementConfig(),
          routeSettings: routeSettings,
        );
        await store.markShown(announcement.id);
        return outcome;
      } finally {
        _release();
      }
    } finally {
      _claimed.remove(claim);
    }
  }

  /// Opens a sheet listing [entries] so the user can start a guide, then
  /// runs the one they pick and returns how its tour ended (`notShown` when
  /// the sheet is dismissed or the entry has no tour).
  ///
  /// [storage] (falling back to [OvermarkScope.storage]) decides which
  /// entries with a `tourId` show as seen; [theme], [labels], and [config]
  /// style the tour, as in [show].
  static Future<OvermarkOutcome> showLauncher(
    BuildContext context, {
    required List<OvermarkLauncherEntry> entries,
    String? title,
    OvermarkStorage? storage,
    OvermarkTheme? theme,
    OvermarkLabels? labels,
    OvermarkConfig? config,
  }) {
    return showOvermarkLauncher(
      context,
      entries: entries,
      title: title,
      storage: storage,
      theme: theme,
      labels: labels,
      config: config,
    );
  }

  /// Runs a tour only the first time [tourId] is requested.
  ///
  /// [storage] falls back to [OvermarkScope.storage]; without either the
  /// tour runs once per app launch. Pass an [OvermarkStorage] backed by
  /// `shared_preferences` (see the `overmark_prefs` package) to make it once
  /// per install.
  ///
  /// [markPolicy] controls when the tour is recorded as shown. The default
  /// [OvermarkMarkPolicy.onStart] marks after the first step is ready, just
  /// before the route is pushed.
  ///
  /// A second call for the same [tourId] while the first is queued or
  /// showing returns `notShown`.
  static Future<OvermarkOutcome> showOnce(
    BuildContext context, {
    required String tourId,
    required List<OvermarkStep> steps,
    OvermarkStorage? storage,
    OvermarkMarkPolicy markPolicy = OvermarkMarkPolicy.onStart,
    OvermarkTheme? theme,
    OvermarkLabels? labels,
    OvermarkConfig? config,
    OvermarkController? controller,
    ValueChanged<int>? onStepChanged,
    VoidCallback? onSkip,
    VoidCallback? onFinish,
    OvermarkEventCallback? onEvent,
    OvermarkWhenBusy? whenBusy,
    int priority = 0,
    RouteSettings? routeSettings,
  }) async {
    if (steps.isEmpty || !context.mounted) return OvermarkOutcome.notShown;
    _debugCheckLength(steps);
    final OvermarkScope? scope = OvermarkScope.maybeOf(context);
    final store = storage ?? scope?.storage ?? _sessionStorage;
    final OvermarkConfig resolvedConfig =
        config ?? scope?.config ?? const OvermarkConfig();
    final String claim = 'tour:$tourId';
    if (!_claimed.add(claim)) return OvermarkOutcome.notShown;

    try {
      if (await store.hasShown(tourId) || !context.mounted) {
        return OvermarkOutcome.notShown;
      }
      if (!await _acquire(
        whenBusy ?? scope?.whenBusy ?? OvermarkWhenBusy.skip,
        priority,
      )) {
        return OvermarkOutcome.notShown;
      }

      var cancelled = false;
      try {
        // It may have been marked elsewhere while this call waited in line.
        if (!context.mounted || await store.hasShown(tourId)) {
          return OvermarkOutcome.notShown;
        }
        if (!context.mounted) return OvermarkOutcome.notShown;
        final firstIndex = await findReadyStepIndex(
          steps: steps,
          config: resolvedConfig,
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

        final resolved = await _run(
          context,
          steps: steps,
          firstIndex: firstIndex,
          theme: theme ?? scope?.theme ?? const OvermarkTheme(),
          labels: labels ?? scope?.labels ?? const OvermarkLabels(),
          config: resolvedConfig,
          controller: controller,
          onStepChanged: onStepChanged,
          onSkip: onSkip,
          onFinish: onFinish,
          onActionCompleted: markPolicy == OvermarkMarkPolicy.onAction
              ? () => unawaited(mark())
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
        _release();
      }
    } finally {
      _claimed.remove(claim);
    }
  }
}

/// A call waiting for the slot.
class _Waiter {
  _Waiter(this.priority, this.order);

  final int priority;
  final int order;
  final Completer<bool> completer = Completer<bool>();

  /// Higher priority first, then first come, first served.
  static int compare(_Waiter a, _Waiter b) {
    final int byPriority = b.priority.compareTo(a.priority);
    return byPriority != 0 ? byPriority : a.order.compareTo(b.order);
  }
}
