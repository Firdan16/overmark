import 'dart:async';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:overmark/overmark.dart';
import 'package:overmark_prefs/overmark_prefs.dart';

import '../demos/lazy_list_demo.dart';
import '../shell/glass_nav_bar.dart';
import 'event_log_sheet.dart';
import 'whats_new_demo.dart';

/// All home-shell Overmark.show / showOnce runners.
class HomeTourDemos {
  HomeTourDemos({
    required this.controller,
    required this.storage,
    required this.searchKey,
    required this.scheduleKey,
    required this.startKey,
    required this.logKey,
    required this.youKey,
    required this.focusScroll,
    required this.onOutcome,
    required this.searchText,
    this.onHomeTourCompleted,
  });

  static const String tourId = 'home_tour_v2';
  static const String markCompleteId = 'mark_complete_v1';
  static const String markActionId = 'mark_action_v1';

  final OvermarkController controller;
  final PrefsOvermarkStorage storage;
  final GlobalKey searchKey;
  final GlobalKey scheduleKey;
  final GlobalKey startKey;
  final GlobalKey logKey;
  final GlobalKey youKey;

  /// The Focus tab's list. The lab sits below the fold, where the list has
  /// already unmounted the search field, so steps scroll back up first.
  final ScrollController focusScroll;
  final ValueChanged<OvermarkOutcome> onOutcome;

  /// The search field's text, for the 0.6 input-step demo.
  final TextEditingController searchText;

  /// Runs when the Focus tour finishes, however it was started, so the
  /// checklist's "Take the quick tour" ticks itself.
  final VoidCallback? onHomeTourCompleted;

  void _report(OvermarkOutcome outcome) {
    if (outcome == OvermarkOutcome.completed) onHomeTourCompleted?.call();
    onOutcome(outcome);
  }

  List<OvermarkStep> get steps => <OvermarkStep>[
        OvermarkStep(
          anchorKey: searchKey,
          id: 'search',
          prepare: _revealTop,
          title: 'Jump to anything',
          message:
              'Find a project, note, or past session without leaving focus.',
        ),
        OvermarkStep(
          anchorKey: scheduleKey,
          id: 'schedule',
          title: 'Your schedule',
          message:
              'Your day as a short timeline. Tap a block to load it into the timer.',
        ),
        OvermarkStep(
          anchorKey: startKey,
          prepare: _revealTop,
          id: 'start',
          title: 'Start a session',
          message:
              'Tap Start session to begin — the tour waits for your action.',
          gate: OvermarkStepGate.action,
        ),
        OvermarkStep(
          anchorKey: logKey,
          id: 'sessions',
          title: 'Sessions',
          message:
              'Open Sessions for prepare, scroll-follow, and teach-by-doing on '
              'a lazy list row.',
          // Match the nav chip — wide Expanded + circle used longestSide and
          // blew the hole up; rrect follows the tight icon+label bounds.
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          radius: 18,
        ),
        OvermarkStep(
          anchorKey: youKey,
          id: 'you',
          title: 'You',
          message:
              'Coaching tips, tip presence, and a quiet tour of that screen.',
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          radius: 18,
        ),
      ];

  Future<void> showFirstRun(BuildContext context) async {
    final OvermarkOutcome outcome = await Overmark.showOnce(
      context,
      tourId: tourId,
      storage: storage,
      controller: controller,
      steps: steps,
    );
    _report(outcome);
  }

  Future<void> replayDefault(BuildContext context) async {
    _report(
      await Overmark.show(
        context,
        controller: controller,
        steps: steps,
      ),
    );
  }

  Future<void> replayActionOnly(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        controller: controller,
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: startKey,
            prepare: _revealTop,
            title: 'Teach by doing',
            message:
                'Tap the highlighted control. Next stays hidden until you do.',
            gate: OvermarkStepGate.action,
          ),
        ],
      ),
    );
  }

  Future<void> replayCustom(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        controller: controller,
        labels: const OvermarkLabels(
          next: 'Next',
          previous: 'Back',
          skip: 'Skip',
          done: 'Done',
        ),
        theme: OvermarkTheme(
          scrimColor: const Color(0xFF0A0A0A).withAlpha(200),
          spotlightBorderColor: const Color(0xFFFFFFFF).withAlpha(220),
          spotlightBorderWidth: 1.5,
          spotlightRadius: 14,
          spotlightPadding: const EdgeInsets.all(8),
          cardColor: const Color(0xFF171717),
          cardRadius: 16,
          cardPadding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          titleStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: Color(0xFFF4F4F4),
          ),
          messageStyle: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: Color(0xFFA8A8A8),
          ),
          skipStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7A7A7A),
          ),
          buttonColor: const Color(0xFF2563EB),
          buttonLabelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          buttonRadius: 10,
          indicatorActiveColor: const Color(0xFF2563EB),
          indicatorColor: const Color(0xFF3A3A3A),
        ),
        config: const OvermarkConfig(advanceOnBarrierTap: false),
        steps: steps,
      ),
    );
  }

  Future<void> replayNoLeader(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        controller: controller,
        theme: const OvermarkTheme(showLeaderLine: false),
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: searchKey,
            prepare: _revealTop,
            title: 'No leader line',
            message:
                'showLeaderLine: false — the card explains without an arrow.',
          ),
          OvermarkStep(
            anchorKey: scheduleKey,
            title: 'Still docks',
            message: 'Placement still avoids the hole; only the arrow is off.',
          ),
        ],
      ),
    );
  }

  Future<void> replayLockBack(BuildContext context) async {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'System / gesture back is locked. Use Skip or Got it to leave.',
        ),
        duration: const Duration(seconds: 3),
        margin: GlassNavMetrics.snackBarMargin(context),
      ),
    );
    onOutcome(
      await Overmark.show(
        context,
        controller: controller,
        config: const OvermarkConfig(dismissible: false),
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: searchKey,
            prepare: _revealTop,
            title: 'Back is locked',
            message:
                'Try the system back gesture — the tour stays. Skip still works.',
          ),
          OvermarkStep(
            anchorKey: startKey,
            prepare: _revealTop,
            title: 'Finish when ready',
            message:
                'Got it ends the tour. dismissible: false only blocks pop.',
          ),
        ],
      ),
    );
  }

  Future<void> demoMarkComplete(BuildContext context) async {
    final OvermarkOutcome outcome = await Overmark.showOnce(
      context,
      tourId: markCompleteId,
      storage: storage,
      markPolicy: OvermarkMarkPolicy.onComplete,
      controller: controller,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: searchKey,
          prepare: _revealTop,
          title: 'Mark on complete',
          message:
              'Skip now and the flag stays clear. Finish with Got it to mark.',
        ),
        OvermarkStep(
          anchorKey: scheduleKey,
          title: 'Finish to persist',
          message: 'Only OvermarkOutcome.completed writes the once-only flag.',
        ),
      ],
    );
    if (!context.mounted) return;
    await _reportMark(context, markCompleteId, outcome, 'onComplete');
  }

  Future<void> demoMarkAction(BuildContext context) async {
    final OvermarkOutcome outcome = await Overmark.showOnce(
      context,
      tourId: markActionId,
      storage: storage,
      markPolicy: OvermarkMarkPolicy.onAction,
      controller: controller,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: startKey,
          prepare: _revealTop,
          title: 'Mark on action',
          message: 'Tap Start session — the flag is written on completeAction.',
          gate: OvermarkStepGate.action,
        ),
      ],
    );
    if (!context.mounted) return;
    await _reportMark(context, markActionId, outcome, 'onAction');
  }

  Future<void> resetFlags(BuildContext context) async {
    await storage.reset(tourId);
    await storage.reset(markCompleteId);
    await storage.reset(markActionId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'All once-only flags cleared (home, mark complete, mark action).',
        ),
        margin: GlassNavMetrics.snackBarMargin(context),
      ),
    );
  }

  /// Analytics: logs every [OvermarkEvent] and shows the log afterwards.
  Future<void> demoEvents(BuildContext context) async {
    final List<OvermarkEvent> log = <OvermarkEvent>[];
    final OvermarkOutcome outcome = await Overmark.show(
      context,
      controller: controller,
      steps: steps,
      onEvent: log.add,
    );
    onOutcome(outcome);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) => EventLogSheet(events: log),
    );
  }

  /// Localised copy, including what screen readers hear for each step.
  Future<void> demoLabels(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        controller: controller,
        labels: const OvermarkLabels(
          next: 'Lanjut',
          previous: 'Kembali',
          skip: 'Lewati',
          done: 'Selesai',
          tour: 'Tur panduan',
          stepProgress: 'Langkah {current} dari {total}',
        ),
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: searchKey,
            prepare: _revealTop,
            title: 'Cari apa saja',
            message: 'Pembaca layar membacakan: "Langkah 1 dari 2. Cari apa '
                'saja. ..." saat langkah ini muncul.',
          ),
          OvermarkStep(
            anchorKey: scheduleKey,
            title: 'Jadwal kamu',
            message: 'Semua teks tombol dan pengumuman bisa diterjemahkan '
                'lewat OvermarkLabels.',
          ),
        ],
      ),
    );
  }

  /// 0.4: steps name their targets with [OvermarkAnchor] ids instead of
  /// GlobalKeys, and tapping the anchor finishes the action step by itself.
  Future<void> demoAnchors(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        // No controller: nothing in the app calls completeAction for this
        // tour. The OvermarkAnchor around Start session does it.
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorId: 'widgets',
            id: 'widgets',
            prepare: _revealTop,
            title: 'Named anchors',
            message: "Wrap a widget in OvermarkAnchor(id: 'widgets') and "
                "point a step at anchorId: 'widgets'. No GlobalKey to pass "
                'around.',
          ),
          const OvermarkStep(
            anchorId: 'start',
            id: 'start',
            title: 'Tap Start session',
            message: 'This action step ends when the anchor is tapped. The '
                'app does not call completeAction.',
            gate: OvermarkStepGate.action,
          ),
        ],
      ),
    );
  }

  /// 0.4: three requests at once. The scope in app.dart queues them, and
  /// priority decides who goes next.
  Future<void> demoQueue(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Three requests at once: tour A, a low-priority announcement, '
          'then tour B with priority 10. Watch the order.',
        ),
        duration: const Duration(seconds: 3),
        margin: GlassNavMetrics.snackBarMargin(context),
      ),
    );
    final Future<OvermarkOutcome> a = Overmark.show(
      context,
      steps: <OvermarkStep>[
        const OvermarkStep(
          anchorId: 'recent',
          title: 'A: first in',
          message: 'Took the free slot, so it shows now. B and the '
              'announcement are waiting.',
        ),
      ],
    );
    final Future<OvermarkAnnouncementOutcome> note = Overmark.showAnnouncement(
      context,
      priority: -1,
      announcement: OvermarkAnnouncement(
        id: 'queue-demo',
        eyebrow: 'Queued',
        title: 'Last in line',
        message: 'Priority -1, so it waited for both tours.',
        items: const <OvermarkAnnouncementItem>[
          OvermarkAnnouncementItem(
            id: 'queue',
            title: 'Nothing was lost',
            description: 'With OvermarkWhenBusy.queue a busy call waits '
                'instead of returning notShown.',
            icon: Icons.low_priority_rounded,
          ),
        ],
      ),
    );
    final Future<OvermarkOutcome> b = Overmark.show(
      context,
      priority: 10,
      steps: <OvermarkStep>[
        const OvermarkStep(
          anchorId: 'recent',
          title: 'B: priority 10',
          message: 'Asked for after the announcement, but its higher '
              'priority moved it ahead.',
        ),
      ],
    );
    onOutcome(await a);
    onOutcome(await b);
    await note;
  }

  /// 0.5: the onboarding checklist on the Focus tab.
  static const String checklistId = 'still_onboarding_v1';

  /// 0.5: tasks of the onboarding checklist. [openSessions] and
  /// [openWidgets] take the user to the real feature; home_page ticks those
  /// items when the user gets there.
  List<OvermarkChecklistItem> checklistItems({
    required VoidCallback openSessions,
    required Future<void> Function() openWidgets,
  }) {
    return <OvermarkChecklistItem>[
      OvermarkChecklistItem(
        id: 'tour',
        title: 'Take the quick tour',
        description: 'Five stops around the Focus screen.',
        icon: Icons.explore_outlined,
        steps: steps,
      ),
      const OvermarkChecklistItem(
        id: 'session',
        title: 'Start your first session',
        description: 'Ticks itself when you press Start session.',
        icon: Icons.play_circle_outline_rounded,
      ),
      OvermarkChecklistItem(
        id: 'sessions',
        title: 'Look through Sessions',
        description: 'Your history lives on the Sessions tab.',
        icon: Icons.view_list_outlined,
        onStart: (BuildContext context) => openSessions(),
      ),
      OvermarkChecklistItem(
        id: 'widgets',
        title: "See what's new",
        description: 'Home screen widgets for Android and iOS.',
        icon: Icons.widgets_outlined,
        onStart: (BuildContext context) => openWidgets(),
      ),
    ];
  }

  /// 0.5: guides listed by the help button in the Focus header.
  List<OvermarkLauncherEntry> get guides => <OvermarkLauncherEntry>[
        OvermarkLauncherEntry(
          title: 'Tour of Focus',
          description: 'Search, schedule, and starting a session.',
          icon: Icons.explore_outlined,
          // Same id as the first-run showOnce, so it shows as seen.
          tourId: tourId,
          steps: steps,
        ),
        OvermarkLauncherEntry(
          title: 'Whisper tips',
          description: 'Gentle hints that do not block the screen.',
          icon: Icons.chat_bubble_outline_rounded,
          steps: <OvermarkStep>[
            OvermarkStep(
              anchorKey: searchKey,
              prepare: _revealTop,
              title: 'Search',
              message: 'Find a project, note, or past session.',
            ),
            OvermarkStep(
              anchorKey: scheduleKey,
              title: 'Schedule',
              message: 'Tap a block to load it into the timer.',
            ),
          ],
        ),
        const OvermarkLauncherEntry(
          title: 'Starting a session',
          description: 'One step: press Start session.',
          icon: Icons.play_circle_outline_rounded,
          steps: <OvermarkStep>[
            OvermarkStep(
              anchorId: 'start',
              title: 'Press Start session',
              message: 'The tour ends when you tap it.',
              gate: OvermarkStepGate.action,
            ),
          ],
        ),
      ];

  /// Whisper: light scrim, pointers pass through under the tip.
  Future<void> demoWhisper(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        controller: controller,
        theme: OvermarkTheme(
          scrimColor: Colors.black.withAlpha(55),
          showLeaderLine: false,
        ),
        config: const OvermarkConfig(
          pointerMode: OvermarkPointerMode.whisper,
          advanceOnBarrierTap: false,
        ),
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: searchKey,
            prepare: _revealTop,
            title: 'Whisper mode',
            message: 'Scrim is soft and non-blocking — tap around the tip. '
                'The card still receives presses.',
          ),
          OvermarkStep(
            anchorKey: scheduleKey,
            title: 'Contextual tip',
            message: 'Use whisper for gentle hints that do not freeze the UI.',
          ),
        ],
      ),
    );
  }

  /// [OvermarkStep.prepare] for anchors near the top of the Focus tab.
  Future<void> _revealTop(BuildContext context) async {
    if (!focusScroll.hasClients || focusScroll.offset == 0) return;
    await focusScroll.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _reportMark(
    BuildContext context,
    String tourId,
    OvermarkOutcome outcome,
    String policy,
  ) async {
    onOutcome(outcome);
    final bool shown = await storage.hasShown(tourId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$policy → ${outcome.name}. Flag stored: $shown',
        ),
        duration: const Duration(seconds: 4),
        margin: GlassNavMetrics.snackBarMargin(context),
      ),
    );
  }

  void _note(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 4),
        margin: GlassNavMetrics.snackBarMargin(context),
      ),
    );
  }

  /// 0.6: an input step. The tour waits until two characters are typed in
  /// the real search field, then offers Next; the keyboard closes when it
  /// moves on.
  Future<void> demoInput(BuildContext context) async {
    searchText.clear();
    onOutcome(
      await Overmark.show(
        context,
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: searchKey,
            id: 'type',
            prepare: _revealTop,
            title: 'Type to search',
            message: 'Type at least two letters. Next appears when you have.',
            gate: OvermarkStepGate.input,
            inputController: searchText,
            inputComplete: (String text) => text.trim().length >= 2,
          ),
          OvermarkStep(
            anchorKey: scheduleKey,
            id: 'after',
            title: 'Nicely done',
            message: 'Input steps teach by typing, like action steps teach '
                'by tapping.',
          ),
        ],
      ),
    );
  }

  /// 0.6: steps for features the user already used are left out. Tapping
  /// the search field, a schedule block, or Start session records the use.
  Future<void> demoSkipIfUsed(BuildContext context) async {
    final OvermarkOutcome outcome = await Overmark.show(
      context,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: searchKey,
          prepare: _revealTop,
          skipIfUsed: 'search',
          title: 'Search',
          message: 'Shown because you have not searched yet. Tap the field '
              'once and this step is skipped next time.',
        ),
        OvermarkStep(
          anchorKey: scheduleKey,
          skipIfUsed: 'schedule',
          title: 'Schedule',
          message: 'Tap a block to load it; then this step is skipped.',
        ),
        OvermarkStep(
          anchorKey: startKey,
          skipIfUsed: 'start_session',
          title: 'Start session',
          message: 'Gone from this tour once you have started a session.',
        ),
      ],
    );
    onOutcome(outcome);
    if (outcome == OvermarkOutcome.notShown && context.mounted) {
      _note(
        context,
        'Nothing to teach: you have used all three. Reset from You → Data.',
      );
    }
  }

  /// 0.6: the second step opens the Sessions page, and the tour follows.
  Future<void> demoNextPage(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: logKey,
            title: 'Your sessions',
            message: 'Next, the tour opens the Sessions page and carries on '
                'there.',
          ),
          OvermarkStep(
            anchorId: 'find_deep_focus',
            title: 'Find deep focus',
            message: 'Same tour, new page. Back is gone here: the first step '
                'is on the page underneath.',
            navigate: (BuildContext context) async {
              unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LazyListDemoPage(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// 0.6: an action step with a hand tapping the hole.
  Future<void> demoTapHint(BuildContext context) async {
    onOutcome(
      await Overmark.show(
        context,
        controller: controller,
        theme: const OvermarkTheme(tapHint: true),
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: startKey,
            prepare: _revealTop,
            title: 'Press Start session',
            message: 'The hand shows where to tap. It holds still when the '
                'system asks for less motion.',
            gate: OvermarkStepGate.action,
          ),
        ],
      ),
    );
  }

  /// 0.6: What's New as if the app had just updated from 1.2 to
  /// [stillVersion]. Forgets which releases were seen, then shows them.
  Future<void> demoWhatsNew(BuildContext context) async {
    await storage.markShown('whatsnew:started');
    final List<OvermarkRelease> releases =
        stillReleases(scheduleKey, reveal: _revealTop);
    for (final OvermarkRelease release in releases) {
      if (release.version != '1.2.0') {
        await storage.reset('whatsnew:${release.version}');
      }
    }
    if (!context.mounted) return;
    _note(
        context, 'Pretending Still just updated from 1.2.0 to $stillVersion.');
    final OvermarkWhatsNewResult result = await Overmark.showWhatsNew(
      context,
      currentVersion: stillVersion,
      releases: releases,
    );
    final OvermarkOutcome? tour = result.tour;
    if (tour != null) onOutcome(tour);
  }
}
