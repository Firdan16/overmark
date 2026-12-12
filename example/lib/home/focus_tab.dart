// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:overmark/overmark.dart';

import '../data/schedule_blocks.dart';
import '../lab/overmark_lab.dart';
import '../lab/widget_announcement_demo.dart';
import '../shell/glass_nav_bar.dart';
import '../theme/still_motion.dart';
import 'widgets/progress_track.dart';
import 'widgets/recent_row.dart';
import 'widgets/schedule_tile.dart';
import 'widgets/search_field.dart';
import 'widgets/start_button.dart';
import 'widgets/status_chip.dart';

class FocusTab extends StatelessWidget {
  const FocusTab({
    required this.dark,
    required this.reduceMotion,
    required this.enter,
    required this.statusPulse,
    required this.stagger,
    required this.running,
    required this.ctaPressed,
    required this.activeBlock,
    required this.lastOutcome,
    required this.searchKey,
    required this.scrollController,
    required this.scheduleKey,
    required this.startKey,
    required this.onCtaTapDown,
    required this.onCtaTapUp,
    required this.onCtaTapCancel,
    required this.onSelectBlock,
    required this.onReplay,
    required this.onAction,
    required this.onNoLeader,
    required this.onLockBack,
    required this.onMarkComplete,
    required this.onMarkAction,
    required this.onCustom,
    required this.onWhisper,
    required this.onEvents,
    required this.onLabels,
    required this.onAnchors,
    required this.onQueue,
    required this.onInput,
    required this.onSkipIfUsed,
    required this.onNextPage,
    required this.onTapHint,
    required this.onWhatsNew,
    required this.searchController,
    required this.onOpenWidgets,
    required this.checklist,
    required this.checklistItems,
    required this.guides,
    required this.onChecklistDone,
    this.onGuideOutcome,
    super.key,
  });

  final bool dark;
  final bool reduceMotion;
  final AnimationController enter;
  final AnimationController statusPulse;
  final Animation<double> Function(double start, double end) stagger;
  final bool running;
  final bool ctaPressed;
  final int activeBlock;
  final String lastOutcome;
  final GlobalKey searchKey;

  /// Lets the lab tours scroll back up to anchors above the fold.
  final ScrollController scrollController;
  final GlobalKey scheduleKey;
  final GlobalKey startKey;
  final VoidCallback onCtaTapDown;
  final VoidCallback onCtaTapUp;
  final VoidCallback onCtaTapCancel;
  final ValueChanged<int> onSelectBlock;
  final VoidCallback onReplay;
  final VoidCallback onAction;
  final VoidCallback onNoLeader;
  final VoidCallback onLockBack;
  final VoidCallback onMarkComplete;
  final VoidCallback onMarkAction;
  final VoidCallback onCustom;
  final VoidCallback onWhisper;
  final VoidCallback onEvents;
  final VoidCallback onLabels;
  final VoidCallback onAnchors;
  final VoidCallback onQueue;

  /// 0.6 lab demos.
  final VoidCallback onInput;
  final VoidCallback onSkipIfUsed;
  final VoidCallback onNextPage;
  final VoidCallback onTapHint;
  final VoidCallback onWhatsNew;

  /// The search field's text, watched by the 0.6 input step.
  final TextEditingController searchController;
  final VoidCallback onOpenWidgets;

  /// 0.5: onboarding checklist progress, ticked from home_page as well.
  final OvermarkChecklistController checklist;
  final List<OvermarkChecklistItem> checklistItems;

  /// 0.5: guides the help button in the header lists.
  final List<OvermarkLauncherEntry> guides;
  final VoidCallback onChecklistDone;

  /// How a guide picked from the help button ended.
  final ValueChanged<OvermarkOutcome>? onGuideOutcome;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Block block = today[activeBlock];
    final double bottomInset = GlassNavMetrics.contentBottomInset(context);

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : stagger(0.0, 0.35),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Row(
                children: <Widget>[
                  Text('Still', style: text.titleLarge),
                  const SizedBox(width: 12),
                  StatusChip(
                    running: running,
                    pulse: statusPulse,
                    reduceMotion: reduceMotion,
                  ),
                  const Spacer(),
                  // 0.5: users can start any guide themselves. The 1.4.0
                  // What's New tour points here by id.
                  OvermarkAnchor(
                    id: 'guides',
                    completesAction: false,
                    child: OvermarkLauncherButton(
                      entries: guides,
                      onOutcome: onGuideOutcome,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(24, 32, 24, bottomInset),
              children: <Widget>[
                FadeSlide(
                  animation: reduceMotion
                      ? const AlwaysStoppedAnimation<double>(1)
                      : stagger(0.08, 0.42),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Tue · focus block',
                        style: text.labelSmall?.copyWith(
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                      AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        switchInCurve: easeOut,
                        switchOutCurve: easeOut,
                        transitionBuilder:
                            (Widget child, Animation<double> anim) {
                          return FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.06),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          running ? '24:17' : '25:00',
                          key: ValueKey<bool>(running),
                          style: text.displayLarge,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        child: Text(
                          '${block.label} · product spec',
                          key: ValueKey<String>(block.label),
                          style: text.bodyMedium,
                        ),
                      ),
                      const SizedBox(height: 26),
                      // Named anchor for the 0.4 demos; the GlobalKey still
                      // serves the original tours.
                      OvermarkAnchor(
                        id: 'start',
                        child: StartButton(
                          key: startKey,
                          running: running,
                          pressed: ctaPressed,
                          reduceMotion: reduceMotion,
                          onTapDown: onCtaTapDown,
                          onTapUp: onCtaTapUp,
                          onTapCancel: onCtaTapCancel,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                FadeSlide(
                  animation: reduceMotion
                      ? const AlwaysStoppedAnimation<double>(1)
                      : stagger(0.18, 0.52),
                  // 0.6: a tap on the field records that search was used,
                  // so the "Skip if used" demo leaves its step out.
                  child: OvermarkAnchor(
                    id: 'search',
                    marksUsed: true,
                    child: SearchField(
                      key: searchKey,
                      dark: dark,
                      controller: searchController,
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                FadeSlide(
                  animation: reduceMotion
                      ? const AlwaysStoppedAnimation<double>(1)
                      : stagger(0.26, 0.58),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text('Schedule', style: text.titleMedium),
                          const Spacer(),
                          Text(
                            '3 of 5 done',
                            style: text.labelSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ProgressTrack(
                        progress: 3 / 5,
                        dark: dark,
                        reduceMotion: reduceMotion,
                        enter: enter,
                      ),
                      const SizedBox(height: 16),
                      // 0.5: a beacon until the user taps a block (or the
                      // dot, which explains it in a whisper tip).
                      OvermarkBeacon(
                        id: 'schedule_blocks_v1',
                        title: 'Load a block',
                        message: 'Tap any block to load it into the timer.',
                        child: SizedBox(
                          key: scheduleKey,
                          height: 118,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: today.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 10),
                            itemBuilder: (BuildContext context, int index) {
                              final double delay =
                                  0.32 + (index * 0.05).clamp(0.0, 0.25);
                              return FadeSlide(
                                animation: reduceMotion
                                    ? const AlwaysStoppedAnimation<double>(1)
                                    : stagger(
                                        delay,
                                        (delay + 0.28).clamp(0.0, 1.0),
                                      ),
                                child: ScheduleTile(
                                  block: today[index],
                                  selected: index == activeBlock,
                                  dark: dark,
                                  onTap: () => onSelectBlock(index),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                FadeSlide(
                  animation: reduceMotion
                      ? const AlwaysStoppedAnimation<double>(1)
                      : stagger(0.34, 0.62),
                  child: OvermarkAnchor(
                    id: 'widgets',
                    child: WidgetAnnouncementLauncher(
                      onPressed: onOpenWidgets,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // 0.5: onboarding checklist; it collapses once all done.
                OvermarkChecklist(
                  controller: checklist,
                  title: 'Get started with Still',
                  items: checklistItems,
                  hideWhenDone: true,
                  onAllDone: onChecklistDone,
                ),
                const SizedBox(height: 16),
                FadeSlide(
                  animation: reduceMotion
                      ? const AlwaysStoppedAnimation<double>(1)
                      : stagger(0.40, 0.72),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      OvermarkAnchor(
                        id: 'recent',
                        child: Text('Recent', style: text.titleMedium),
                      ),
                      const SizedBox(height: 6),
                      const RecentRow(
                        title: 'Write RFC outline',
                        meta: '50 min · yesterday',
                      ),
                      const RecentRow(
                        title: 'Refactor onboarding',
                        meta: '25 min · yesterday',
                      ),
                      const RecentRow(
                        title: 'Read research notes',
                        meta: '15 min · Mon',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                FadeSlide(
                  animation: reduceMotion
                      ? const AlwaysStoppedAnimation<double>(1)
                      : stagger(0.52, 0.85),
                  child: OvermarkLab(
                    lastOutcome: lastOutcome,
                    onReplay: onReplay,
                    onAction: onAction,
                    onNoLeader: onNoLeader,
                    onLockBack: onLockBack,
                    onMarkComplete: onMarkComplete,
                    onMarkAction: onMarkAction,
                    onCustom: onCustom,
                    onWhisper: onWhisper,
                    onEvents: onEvents,
                    onLabels: onLabels,
                    onAnchors: onAnchors,
                    onQueue: onQueue,
                    onInput: onInput,
                    onSkipIfUsed: onSkipIfUsed,
                    onNextPage: onNextPage,
                    onTapHint: onTapHint,
                    onWhatsNew: onWhatsNew,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
