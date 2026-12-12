import 'flutter_material.dart';

import 'overmark_announcement.dart';
import 'overmark_outcome.dart';
import 'overmark_step.dart';
import 'overmark_theme.dart' show OvermarkLabels;

/// What changed in one version of the app, for `Overmark.showWhatsNew`.
///
/// ```dart
/// OvermarkRelease(
///   version: '1.4.0',
///   title: 'Sessions got smarter',
///   items: <OvermarkAnnouncementItem>[
///     OvermarkAnnouncementItem(
///       id: 'pin',
///       title: 'Pin a session',
///       description: 'Keep your favourite block at the top.',
///     ),
///   ],
///   tour: <OvermarkStep>[
///     OvermarkStep(anchorId: 'pin', title: 'Pin it here'),
///   ],
/// )
/// ```
@immutable
class OvermarkRelease {
  /// Describes the release [version].
  ///
  /// Throws an [ArgumentError] when [version] is blank or [items] is empty.
  OvermarkRelease({
    required this.version,
    required List<OvermarkAnnouncementItem> items,
    this.title,
    this.message,
    List<OvermarkStep> tour = const <OvermarkStep>[],
  })  : items = List<OvermarkAnnouncementItem>.unmodifiable(items),
        tour = List<OvermarkStep>.unmodifiable(tour) {
    if (version.trim().isEmpty) {
      throw ArgumentError.value(version, 'version', 'must not be empty');
    }
    if (items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'must not be empty');
    }
  }

  /// The app version this release shipped in, such as `1.4.0`. Build
  /// metadata (`+12`) is ignored, and `1.4` is the same as `1.4.0`.
  final String version;

  /// What is new, one item per change.
  final List<OvermarkAnnouncementItem> items;

  /// Headline for the sheet when this is the newest release shown. Defaults
  /// to [OvermarkLabels.whatsNewTitle].
  final String? title;

  /// One line under the headline when this is the newest release shown.
  final String? message;

  /// A short tour of the changes, offered from the sheet's button. Its
  /// label becomes [OvermarkLabels.whatsNewTour] when any release shown has
  /// a tour.
  final List<OvermarkStep> tour;
}

/// How `Overmark.showWhatsNew` went.
@immutable
class OvermarkWhatsNewResult {
  /// Creates a result.
  const OvermarkWhatsNewResult({
    required this.announcement,
    this.tour,
    this.versions = const <String>[],
  });

  /// Nothing was shown: no release was new to this user, it was the first
  /// run, or another tour held the slot.
  static const OvermarkWhatsNewResult notShown = OvermarkWhatsNewResult(
    announcement: OvermarkAnnouncementOutcome.notShown,
  );

  /// How the sheet ended.
  final OvermarkAnnouncementOutcome announcement;

  /// How the tour of the changes ended, or null when none ran (no release
  /// had one, or the sheet was dismissed instead of confirmed).
  final OvermarkOutcome? tour;

  /// The versions the sheet covered, newest first.
  final List<String> versions;

  /// Whether the sheet was shown.
  bool get wasShown => announcement != OvermarkAnnouncementOutcome.notShown;
}
