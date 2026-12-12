import 'dart:async';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:overmark/overmark.dart';
import 'package:overmark_prefs/overmark_prefs.dart';

import '../demos/lazy_list_demo.dart';
import '../home/focus_tab.dart';
import '../home/preferences_tab.dart';
import '../lab/home_tours.dart';
import '../lab/whats_new_demo.dart';
import '../lab/widget_announcement_demo.dart';
import '../theme/still_motion.dart';
import 'glass_nav_bar.dart';
import 'still_atmosphere.dart';

class HomePage extends StatefulWidget {
  const HomePage({required this.onToggleBrightness, super.key});

  final VoidCallback onToggleBrightness;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  // Same keys as the OvermarkScope's storage in app.dart; kept here so the
  // lab can reset flags.
  final PrefsOvermarkStorage _storage = PrefsOvermarkStorage();
  late final OvermarkChecklistController _checklist =
      OvermarkChecklistController(
    id: HomeTourDemos.checklistId,
    storage: _storage,
  );
  final OvermarkController _tourController = OvermarkController();
  bool _announcementScheduled = false;
  final GlobalKey _searchKey = GlobalKey();
  final GlobalKey _scheduleKey = GlobalKey();
  final GlobalKey _startKey = GlobalKey();
  final GlobalKey _logKey = GlobalKey();
  final GlobalKey _youKey = GlobalKey();

  final ScrollController _focusScroll = ScrollController();
  final TextEditingController _searchText = TextEditingController();
  late final HomeTourDemos _tours;
  late final AnimationController _enter;
  late final AnimationController _statusPulse;
  late final AnimationController _sessionBreath;

  int _tab = 0;
  int _activeBlock = 1;
  String _lastOutcome = '—';
  bool _running = false;
  bool _ctaPressed = false;

  @override
  void initState() {
    super.initState();
    _tours = HomeTourDemos(
      controller: _tourController,
      storage: _storage,
      searchKey: _searchKey,
      scheduleKey: _scheduleKey,
      startKey: _startKey,
      logKey: _logKey,
      youKey: _youKey,
      focusScroll: _focusScroll,
      onOutcome: _record,
      searchText: _searchText,
      onHomeTourCompleted: () => unawaited(_checklist.complete('tour')),
    );
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..forward();
    _statusPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _sessionBreath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _tours.showFirstRun(context);
      if (!mounted) return;
      await _showWidgetAnnouncementOnce();
      if (!mounted) return;
      // 0.6: release notes the user missed. A fresh install records them as
      // seen and shows nothing; the lab's "What's new" fakes an update.
      await Overmark.showWhatsNew(
        context,
        currentVersion: stillVersion,
        releases: stillReleases(_scheduleKey),
      );
    });
  }

  @override
  void dispose() {
    _checklist.dispose();
    _focusScroll.dispose();
    _searchText.dispose();
    _enter.dispose();
    _statusPulse.dispose();
    _sessionBreath.dispose();
    super.dispose();
  }

  Future<void> _showWidgetAnnouncementOnce() async {
    if (_announcementScheduled || !mounted) return;
    _announcementScheduled = true;
    // Storage comes from the OvermarkScope in app.dart.
    final OvermarkAnnouncementOutcome outcome =
        await Overmark.showAnnouncementOnce(
      context,
      announcement: buildWidgetAnnouncement(),
    );
    // Seeing it on first run counts as "See what's new" on the checklist.
    if (outcome != OvermarkAnnouncementOutcome.notShown) {
      await _checklist.complete('widgets');
    }
  }

  Future<void> _openWidgetAnnouncement() async {
    if (!mounted) return;
    await Overmark.showAnnouncement(
      context,
      announcement: buildWidgetAnnouncement(),
    );
  }

  void _selectTab(int index) {
    setState(() => _tab = index);
    // Checklist: visiting Sessions is the task itself.
    if (index == 1) unawaited(_checklist.complete('sessions'));
  }

  /// A guide from the header's help button. "Tour of Focus" marks the tour
  /// as seen when it completes, which also counts for the checklist.
  Future<void> _onGuideOutcome(OvermarkOutcome outcome) async {
    _record(outcome);
    if (outcome != OvermarkOutcome.completed) return;
    if (await _storage.hasShown(HomeTourDemos.tourId)) {
      await _checklist.complete('tour');
    }
  }

  void _celebrateChecklist() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("All set. You know your way around Still."),
        margin: GlassNavMetrics.snackBarMargin(context),
      ),
    );
  }

  /// You → Data → Reset: bring back the checklist and the beacon too.
  Future<void> _resetHelp() async {
    await _checklist.reset();
    await _storage.forget(OvermarkBeacon.storageKey('schedule_blocks_v1'));
    // 0.6: forget the usage signals, so "Skip if used" teaches again.
    for (final String feature in <String>[
      'search',
      'schedule',
      'start_session'
    ]) {
      if (!mounted) return;
      await Overmark.forgetUsed(context, feature, storage: _storage);
    }
    OvermarkBeacon.refreshAll();
  }

  void _record(OvermarkOutcome outcome) {
    if (!mounted) return;
    setState(() => _lastOutcome = outcome.name);
  }

  void _toggleSession() {
    setState(() => _running = !_running);
    if (_running) {
      _sessionBreath.repeat(reverse: true);
    } else {
      _sessionBreath
        ..stop()
        ..value = 0;
    }
    HapticFeedback.lightImpact();
  }

  void _selectBlock(int index) {
    // 0.6: a usage signal; tours with skipIfUsed: 'schedule' skip that step.
    unawaited(Overmark.markUsed(context, 'schedule'));
    if (index == _activeBlock) return;
    setState(() {
      _activeBlock = index;
      _running = false;
    });
    _sessionBreath
      ..stop()
      ..value = 0;
    HapticFeedback.selectionClick();
  }

  Animation<double> _stagger(double start, double end) {
    return CurvedAnimation(
      parent: _enter,
      curve: Interval(start, end, curve: easeOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final MediaQueryData mq = MediaQuery.of(context);
    final bool reduceMotion = mq.disableAnimations;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            StillAtmosphere(
              dark: dark,
              running: _running,
              reduceMotion: reduceMotion,
              sessionBreath: _sessionBreath,
              accent: colors.primary,
            ),
            IndexedStack(
              index: _tab,
              children: <Widget>[
                FocusTab(
                  dark: dark,
                  reduceMotion: reduceMotion,
                  enter: _enter,
                  statusPulse: _statusPulse,
                  stagger: _stagger,
                  running: _running,
                  ctaPressed: _ctaPressed,
                  activeBlock: _activeBlock,
                  lastOutcome: _lastOutcome,
                  searchKey: _searchKey,
                  scheduleKey: _scheduleKey,
                  startKey: _startKey,
                  scrollController: _focusScroll,
                  onCtaTapDown: () => setState(() => _ctaPressed = true),
                  onCtaTapUp: () {
                    setState(() => _ctaPressed = false);
                    _toggleSession();
                    _tourController.completeAction();
                    if (_running) {
                      unawaited(_checklist.complete('session'));
                      unawaited(Overmark.markUsed(context, 'start_session'));
                    }
                  },
                  onCtaTapCancel: () => setState(() => _ctaPressed = false),
                  onSelectBlock: _selectBlock,
                  onReplay: () => _tours.replayDefault(context),
                  onAction: () => _tours.replayActionOnly(context),
                  onNoLeader: () => _tours.replayNoLeader(context),
                  onLockBack: () => _tours.replayLockBack(context),
                  onMarkComplete: () => _tours.demoMarkComplete(context),
                  onMarkAction: () => _tours.demoMarkAction(context),
                  onCustom: () => _tours.replayCustom(context),
                  onWhisper: () => _tours.demoWhisper(context),
                  onInput: () => _tours.demoInput(context),
                  onSkipIfUsed: () => _tours.demoSkipIfUsed(context),
                  onNextPage: () => _tours.demoNextPage(context),
                  onTapHint: () => _tours.demoTapHint(context),
                  onWhatsNew: () => _tours.demoWhatsNew(context),
                  searchController: _searchText,
                  onEvents: () => _tours.demoEvents(context),
                  onLabels: () => _tours.demoLabels(context),
                  onAnchors: () => _tours.demoAnchors(context),
                  onQueue: () => _tours.demoQueue(context),
                  onOpenWidgets: _openWidgetAnnouncement,
                  checklist: _checklist,
                  checklistItems: _tours.checklistItems(
                    openSessions: () => _selectTab(1),
                    openWidgets: () async {
                      await _openWidgetAnnouncement();
                      await _checklist.complete('widgets');
                    },
                  ),
                  guides: _tours.guides,
                  onGuideOutcome: (OvermarkOutcome outcome) =>
                      unawaited(_onGuideOutcome(outcome)),
                  onChecklistDone: _celebrateChecklist,
                ),
                const LazyListDemoPage(embedded: true),
                PreferencesTab(
                  onToggleBrightness: widget.onToggleBrightness,
                  storage: _storage,
                  onResetHelp: _resetHelp,
                ),
              ],
            ),
          ],
        ),
        bottomNavigationBar: GlassNavBar(
          selectedIndex: _tab,
          dark: dark,
          logKey: _logKey,
          youKey: _youKey,
          onDestinationSelected: (int index) {
            _selectTab(index);
            HapticFeedback.selectionClick();
          },
        ),
      ),
    );
  }
}
