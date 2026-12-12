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
import 'overmark_version.dart';
import 'overmark_whats_new.dart';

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

    if (!await _acquire(
      whenBusy ?? scope?.whenBusy ?? OvermarkWhenBusy.skip,
      priority,
    )) {
      return OvermarkOutcome.notShown;
    }
    try {
      if (!context.mounted) return OvermarkOutcome.notShown;
      return await _start(
        context,
        requested: steps,
        usage: scope?.storage ?? _sessionStorage,
        tour: _Tour(
          theme: theme ?? scope?.theme ?? const OvermarkTheme(),
          labels: labels ?? scope?.labels ?? const OvermarkLabels(),
          config: config ?? scope?.config ?? const OvermarkConfig(),
          controller: controller,
          onStepChanged: onStepChanged,
          onSkip: onSkip,
          onFinish: onFinish,
          onActionCompleted: onActionCompleted,
          onEvent: onEvent,
          routeSettings: routeSettings,
        ),
      );
    } finally {
      _release();
    }
  }

  /// Leaves out hidden steps, waits for the first ready one, and runs the
  /// tour. The caller holds the slot.
  ///
  /// [beforeRun] runs once the first step is ready; returning false ends the
  /// call as `notShown`.
  static Future<OvermarkOutcome> _start(
    BuildContext context, {
    required List<OvermarkStep> requested,
    required OvermarkStorage usage,
    required _Tour tour,
    Future<bool> Function()? beforeRun,
    ValueChanged<List<OvermarkStep>>? onVisible,
  }) async {
    final NavigatorState navigator = Navigator.of(
      context,
      rootNavigator: tour.config.useRootNavigator,
    );
    // A step that navigates can unmount the page the tour started on; keep
    // going with a context under the same navigator.
    BuildContext live() => context.mounted
        ? context
        : (navigator.mounted ? navigator.overlay?.context : null) ?? context;

    var cancelled = false;
    try {
      final List<OvermarkStep> steps = await _visibleSteps(
        live,
        requested,
        usage,
      );
      if (steps.isEmpty || !live().mounted) return OvermarkOutcome.notShown;
      onVisible?.call(steps);
      final int? firstIndex = await findReadyStepIndex(
        steps: steps,
        config: tour.config,
        contextOf: live,
        isCancelled: () => cancelled,
        from: 0,
        direction: 1,
        runNavigate: true,
      );
      if (firstIndex == null || !live().mounted) {
        return OvermarkOutcome.notShown;
      }
      if (beforeRun != null && !await beforeRun()) {
        return OvermarkOutcome.notShown;
      }
      if (!live().mounted) return OvermarkOutcome.notShown;
      return await _run(
        navigator,
        live,
        steps: steps,
        firstIndex: firstIndex,
        tour: tour,
        isCancelled: () => cancelled,
      );
    } finally {
      cancelled = true;
    }
  }

  /// The steps whose [OvermarkStep.visibleIf] and [OvermarkStep.skipIfUsed]
  /// let them into the tour, checked once.
  static Future<List<OvermarkStep>> _visibleSteps(
    BuildContext Function() live,
    List<OvermarkStep> steps,
    OvermarkStorage usage,
  ) async {
    final List<OvermarkStep> visible = <OvermarkStep>[];
    for (final OvermarkStep step in steps) {
      final String? feature = step.skipIfUsed;
      if (feature != null && await usage.hasShown(overmarkUsageKey(feature))) {
        continue;
      }
      final OvermarkStepCondition? condition = step.visibleIf;
      if (condition != null) {
        final BuildContext context = live();
        if (!context.mounted) return const <OvermarkStep>[];
        bool show;
        try {
          show = await condition(context);
        } catch (error, stack) {
          // A broken condition hides its step rather than the whole tour.
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'overmark',
              context: ErrorDescription(
                'while checking visibleIf of step '
                '"${step.id ?? step.title ?? step.message ?? 'untitled'}"',
              ),
            ),
          );
          show = false;
        }
        if (!show) continue;
      }
      visible.add(step);
    }
    return visible;
  }

  /// Pushes the tour route and reports the start and end of the tour. When a
  /// step opens another page, the route steps off, the page opens, and a new
  /// route continues the tour on top of it.
  ///
  /// The caller holds the slot.
  static Future<OvermarkOutcome> _run(
    NavigatorState navigator,
    BuildContext Function() live, {
    required List<OvermarkStep> steps,
    required int firstIndex,
    required _Tour tour,
    required bool Function() isCancelled,
  }) async {
    final OvermarkEventCallback? onEvent = tour.onEvent;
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
        tourId: tour.tourId,
        stepIndex: firstIndex,
        stepId: steps[firstIndex].id,
        stepCount: steps.length,
      ),
    );

    _active = true;
    var outcome = OvermarkOutcome.dismissed;
    try {
      var start = firstIndex;
      var lowest = 0;
      while (navigator.mounted) {
        int? hop;
        final OvermarkOutcome? result = await navigator.push<OvermarkOutcome>(
          OvermarkRoute(
            steps: steps,
            initialIndex: start,
            lowestIndex: lowest,
            theme: tour.theme,
            labels: tour.labels,
            config: tour.config,
            tourController: tour.controller,
            onStepChanged: tour.onStepChanged,
            onSkip: tour.onSkip,
            onFinish: tour.onFinish,
            onActionCompleted: tour.onActionCompleted,
            onEvent: emit,
            onNavigate: (int index) => hop = index,
            tourId: tour.tourId,
            settings: tour.routeSettings,
          ),
        );
        final int? from = hop;
        if (from == null) {
          outcome = result ?? OvermarkOutcome.dismissed;
          break;
        }
        final int? next = await findReadyStepIndex(
          steps: steps,
          config: tour.config,
          contextOf: live,
          isCancelled: isCancelled,
          from: from,
          direction: 1,
          runNavigate: true,
        );
        if (next == null) {
          // Nothing left to show on the new page: the tour ran its course,
          // as when the last steps' anchors never appear.
          outcome = navigator.mounted
              ? OvermarkOutcome.completed
              : OvermarkOutcome.dismissed;
          if (outcome == OvermarkOutcome.completed) tour.onFinish?.call();
          break;
        }
        start = next;
        // Back stops here: earlier steps are on the page underneath.
        lowest = next;
      }
      return outcome;
    } finally {
      _active = false;
      emit(
        OvermarkEvent(
          type: OvermarkEventType.tourEnded,
          tourId: tour.tourId,
          stepIndex: lastShown,
          stepId: steps[lastShown].id,
          stepCount: steps.length,
          outcome: outcome,
          elapsed: clock.elapsed,
        ),
      );
    }
  }

  /// Records that the user has used the feature [featureId], so tours leave
  /// out steps whose [OvermarkStep.skipIfUsed] names it.
  ///
  /// Call it where the feature really happens (an export finished, a filter
  /// was applied). For a tap on a widget, `OvermarkAnchor(marksUsed: true)`
  /// does the same. [storage] falls back to [OvermarkScope.storage], then to
  /// a store that lasts for this app launch; tours read usage from the same
  /// place.
  static Future<void> markUsed(
    BuildContext context,
    String featureId, {
    OvermarkStorage? storage,
  }) =>
      overmarkMarkUsed(context, featureId, storage);

  /// Whether [markUsed] has recorded [featureId]. [storage] falls back as in
  /// [markUsed].
  static Future<bool> hasUsed(
    BuildContext context,
    String featureId, {
    OvermarkStorage? storage,
  }) =>
      overmarkUsageStorage(context, storage)
          .hasShown(overmarkUsageKey(featureId));

  /// Forgets that [featureId] was used, so steps that skip it come back
  /// (for a "replay tips" setting). Needs an [OvermarkForgetfulStorage], as
  /// the in-memory default and `overmark_prefs` are; with another storage it
  /// does nothing. [storage] falls back as in [markUsed].
  static Future<void> forgetUsed(
    BuildContext context,
    String featureId, {
    OvermarkStorage? storage,
  }) async {
    final OvermarkStorage store = overmarkUsageStorage(context, storage);
    if (store is OvermarkForgetfulStorage) {
      await store.forget(overmarkUsageKey(featureId));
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

  /// Shows what changed since the user last opened the app: one sheet for
  /// every [releases] entry up to [currentVersion] that this user has not
  /// seen, newest first, and then the releases' tours if they ask for them.
  ///
  /// Pass the app's own version (for example from `package_info_plus`) as
  /// [currentVersion]; releases newer than it are kept for later. Each
  /// release is remembered once shown, in [storage] (falling back to
  /// [OvermarkScope.storage], then to this app launch).
  ///
  /// On a fresh install there is nothing new: the first call records every
  /// release up to [currentVersion] as seen and shows nothing. Set
  /// [showOnFirstRun] to show the current version's release anyway, for
  /// example when the app adopts What's New in an update and existing users
  /// should see it.
  ///
  /// When any release shown has a tour, the sheet's button reads
  /// [OvermarkLabels.whatsNewTour] and pressing it runs those tours, newest
  /// first; dismissing the sheet does not. Tours and the sheet share the slot
  /// with other tours, see [whenBusy].
  ///
  /// ```dart
  /// await Overmark.showWhatsNew(
  ///   context,
  ///   currentVersion: packageInfo.version,
  ///   releases: <OvermarkRelease>[
  ///     OvermarkRelease(
  ///       version: '1.4.0',
  ///       title: 'Sessions got smarter',
  ///       items: <OvermarkAnnouncementItem>[pinItem],
  ///       tour: <OvermarkStep>[pinStep],
  ///     ),
  ///   ],
  /// );
  /// ```
  static Future<OvermarkWhatsNewResult> showWhatsNew(
    BuildContext context, {
    required String currentVersion,
    required List<OvermarkRelease> releases,
    OvermarkStorage? storage,
    bool showOnFirstRun = false,
    OvermarkAnnouncementConfig? config,
    OvermarkTheme? theme,
    OvermarkLabels? labels,
    OvermarkConfig? tourConfig,
    OvermarkEventCallback? onEvent,
    OvermarkWhenBusy? whenBusy,
    int priority = 0,
  }) async {
    if (releases.isEmpty || !context.mounted) {
      return OvermarkWhatsNewResult.notShown;
    }
    final OvermarkScope? scope = OvermarkScope.maybeOf(context);
    final OvermarkStorage store = storage ?? scope?.storage ?? _sessionStorage;
    final OvermarkLabels resolvedLabels =
        labels ?? scope?.labels ?? const OvermarkLabels();
    const String claim = 'whatsnew';
    if (!_claimed.add(claim)) return OvermarkWhatsNewResult.notShown;

    try {
      final List<OvermarkRelease> pending = await _pendingReleases(
        store,
        currentVersion: currentVersion,
        releases: releases,
        showOnFirstRun: showOnFirstRun,
      );
      if (pending.isEmpty || !context.mounted) {
        return OvermarkWhatsNewResult.notShown;
      }
      if (!await _acquire(
        whenBusy ?? scope?.whenBusy ?? OvermarkWhenBusy.skip,
        priority,
      )) {
        return OvermarkWhatsNewResult.notShown;
      }
      try {
        if (!context.mounted) return OvermarkWhatsNewResult.notShown;
        final List<OvermarkStep> tours = <OvermarkStep>[
          for (final OvermarkRelease release in pending) ...release.tour,
        ];
        OvermarkAnnouncementConfig sheetConfig = config ??
            scope?.announcementConfig ??
            const OvermarkAnnouncementConfig();
        if (tours.isNotEmpty) {
          sheetConfig =
              sheetConfig.copyWith(closeLabel: resolvedLabels.whatsNewTour);
        }
        final OvermarkAnnouncementOutcome sheet = await _presentAnnouncement(
          context,
          announcement: _whatsNewAnnouncement(pending, resolvedLabels),
          config: sheetConfig,
          routeSettings: null,
        );
        for (final OvermarkRelease release in pending) {
          await store.markShown(
            overmarkWhatsNewKey(normalizeOvermarkVersion(release.version)),
          );
        }
        final List<String> versions = <String>[
          for (final OvermarkRelease release in pending) release.version,
        ];

        OvermarkOutcome? tourOutcome;
        if (sheet == OvermarkAnnouncementOutcome.completed &&
            tours.isNotEmpty &&
            context.mounted) {
          _debugCheckLength(tours);
          tourOutcome = await _start(
            context,
            requested: tours,
            usage: store,
            tour: _Tour(
              theme: theme ?? scope?.theme ?? const OvermarkTheme(),
              labels: resolvedLabels,
              config: tourConfig ?? scope?.config ?? const OvermarkConfig(),
              onEvent: onEvent,
            ),
          );
        }
        return OvermarkWhatsNewResult(
          announcement: sheet,
          tour: tourOutcome,
          versions: versions,
        );
      } finally {
        _release();
      }
    } finally {
      _claimed.remove(claim);
    }
  }

  /// The releases to show now, newest first. On the first run, records the
  /// releases a fresh install should not hear about.
  static Future<List<OvermarkRelease>> _pendingReleases(
    OvermarkStorage store, {
    required String currentVersion,
    required List<OvermarkRelease> releases,
    required bool showOnFirstRun,
  }) async {
    final List<OvermarkRelease> eligible = <OvermarkRelease>[
      for (final OvermarkRelease release in releases)
        if (compareOvermarkVersions(release.version, currentVersion) <= 0)
          release,
    ]..sort(
        (OvermarkRelease a, OvermarkRelease b) =>
            compareOvermarkVersions(b.version, a.version),
      );
    String keyOf(OvermarkRelease release) =>
        overmarkWhatsNewKey(normalizeOvermarkVersion(release.version));

    if (!await store.hasShown(overmarkWhatsNewStartedKey)) {
      await store.markShown(overmarkWhatsNewStartedKey);
      final List<OvermarkRelease> pending = <OvermarkRelease>[
        if (showOnFirstRun)
          for (final OvermarkRelease release in eligible)
            if (compareOvermarkVersions(release.version, currentVersion) == 0)
              release,
      ];
      for (final OvermarkRelease release in eligible) {
        if (!pending.contains(release)) await store.markShown(keyOf(release));
      }
      return pending;
    }

    return <OvermarkRelease>[
      for (final OvermarkRelease release in eligible)
        if (!await store.hasShown(keyOf(release))) release,
    ];
  }

  /// One announcement for [pending] (newest first): the newest release's
  /// headline, and every release's items.
  static OvermarkAnnouncement _whatsNewAnnouncement(
    List<OvermarkRelease> pending,
    OvermarkLabels labels,
  ) {
    final OvermarkRelease newest = pending.first;
    final bool several = pending.length > 1;
    return OvermarkAnnouncement(
      id: overmarkWhatsNewKey(normalizeOvermarkVersion(newest.version)),
      eyebrow: labels.whatsNewVersion(newest.version),
      title: newest.title ?? labels.whatsNewTitle,
      message: newest.message ?? '',
      items: <OvermarkAnnouncementItem>[
        for (final OvermarkRelease release in pending)
          for (final OvermarkAnnouncementItem item in release.items)
            several
                ? OvermarkAnnouncementItem(
                    // Releases may reuse item ids; keep them apart.
                    id: '${normalizeOvermarkVersion(release.version)}:'
                        '${item.id}',
                    title: item.title,
                    description: item.description,
                    category: item.category ??
                        labels.whatsNewVersion(release.version),
                    badge: item.badge,
                    metadata: item.metadata,
                    icon: item.icon,
                    builder: item.builder,
                  )
                : item,
      ],
    );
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

      try {
        // It may have been marked elsewhere while this call waited in line.
        if (!context.mounted || await store.hasShown(tourId)) {
          return OvermarkOutcome.notShown;
        }
        if (!context.mounted) return OvermarkOutcome.notShown;

        var marked = false;
        Future<void> mark() async {
          if (marked) return;
          marked = true;
          await store.markShown(tourId);
        }

        var shownSteps = steps;
        final resolved = await _start(
          context,
          requested: steps,
          usage: store,
          tour: _Tour(
            theme: theme ?? scope?.theme ?? const OvermarkTheme(),
            labels: labels ?? scope?.labels ?? const OvermarkLabels(),
            config: config ?? scope?.config ?? const OvermarkConfig(),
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
          ),
          onVisible: (List<OvermarkStep> visible) => shownSteps = visible,
          beforeRun: () async {
            // Marked once the first step is ready, before the route opens.
            if (markPolicy == OvermarkMarkPolicy.onStart) await mark();
            return true;
          },
        );
        if (resolved == OvermarkOutcome.notShown) return resolved;

        if (markPolicy == OvermarkMarkPolicy.onComplete &&
            resolved == OvermarkOutcome.completed) {
          await mark();
        } else if (markPolicy == OvermarkMarkPolicy.onAction) {
          final hasActionStep = shownSteps.any(
            (OvermarkStep step) => step.gate != OvermarkStepGate.none,
          );
          if (!hasActionStep && resolved == OvermarkOutcome.completed) {
            await mark();
          }
        }

        return resolved;
      } finally {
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

/// How a tour looks and reports, as resolved from the call and the scope.
class _Tour {
  const _Tour({
    required this.theme,
    required this.labels,
    required this.config,
    this.controller,
    this.onStepChanged,
    this.onSkip,
    this.onFinish,
    this.onActionCompleted,
    this.onEvent,
    this.routeSettings,
    this.tourId,
  });

  final OvermarkTheme theme;
  final OvermarkLabels labels;
  final OvermarkConfig config;
  final OvermarkController? controller;
  final ValueChanged<int>? onStepChanged;
  final VoidCallback? onSkip;
  final VoidCallback? onFinish;
  final VoidCallback? onActionCompleted;
  final OvermarkEventCallback? onEvent;
  final RouteSettings? routeSettings;
  final String? tourId;
}
