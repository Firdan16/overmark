import 'package:flutter/widgets.dart';

import 'overmark_announcement_config.dart';
import 'overmark_announcement_storage.dart';
import 'overmark_config.dart';
import 'overmark_storage.dart';
import 'overmark_theme.dart';

/// What `Overmark.show` and friends do when another tour or announcement is
/// already showing.
enum OvermarkWhenBusy {
  /// Return `notShown` straight away. The default, as in 0.3.
  skip,

  /// Wait in line and show once everything ahead of it has closed. Higher
  /// `priority` goes first; equal priorities keep the order they were called.
  queue,
}

/// App-wide defaults for every tour and announcement below it.
///
/// Put it once above your app so each call only says what is specific to
/// that tour:
///
/// ```dart
/// OvermarkScope(
///   theme: OvermarkTheme(buttonColor: brand),
///   labels: const OvermarkLabels(next: 'Lanjut', done: 'Selesai'),
///   storage: PrefsOvermarkStorage(),
///   whenBusy: OvermarkWhenBusy.queue,
///   child: MaterialApp(home: const HomePage()),
/// )
/// ```
///
/// A value passed to `Overmark.show` (or `showOnce`, `showAnnouncement`,
/// `showAnnouncementOnce`) wins over the scope; the scope wins over the
/// package defaults. A nested scope replaces the outer one for its subtree;
/// it does not merge with it.
class OvermarkScope extends InheritedWidget {
  /// Provides defaults to tours and announcements started below [child].
  const OvermarkScope({
    required super.child,
    this.theme,
    this.labels,
    this.config,
    this.storage,
    this.announcementConfig,
    this.announcementStorage,
    this.whenBusy,
    super.key,
  });

  /// Default look of tours.
  final OvermarkTheme? theme;

  /// Default copy of tour controls and screen-reader text.
  final OvermarkLabels? labels;

  /// Default tour behaviour.
  final OvermarkConfig? config;

  /// Where `Overmark.showOnce` remembers shown tours.
  final OvermarkStorage? storage;

  /// Default look and behaviour of announcements.
  final OvermarkAnnouncementConfig? announcementConfig;

  /// Where `Overmark.showAnnouncementOnce` remembers shown announcements.
  final OvermarkAnnouncementStorage? announcementStorage;

  /// What to do when something else is already showing.
  final OvermarkWhenBusy? whenBusy;

  /// The nearest scope above [context], or null.
  ///
  /// Does not register a dependency: tours read their defaults once, when
  /// they start.
  static OvermarkScope? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<OvermarkScope>();
  }

  @override
  bool updateShouldNotify(OvermarkScope oldWidget) {
    return theme != oldWidget.theme ||
        labels != oldWidget.labels ||
        config != oldWidget.config ||
        storage != oldWidget.storage ||
        announcementConfig != oldWidget.announcementConfig ||
        announcementStorage != oldWidget.announcementStorage ||
        whenBusy != oldWidget.whenBusy;
  }
}
