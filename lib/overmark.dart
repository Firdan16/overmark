/// Spotlight coach marks for Flutter onboarding tours.
///
/// Dim the screen, cut a hole around any widget, and explain it in a card:
///
/// ```dart
/// await Overmark.showOnce(
///   context,
///   tourId: 'home_tour_v1',
///   steps: <OvermarkStep>[
///     OvermarkStep(
///       anchorId: 'search', // OvermarkAnchor(id: 'search', child: ...)
///       title: 'Find your next book',
///       message: 'Search by title, author, or topic.',
///     ),
///   ],
/// );
/// ```
library;

export 'src/overmark.dart';
export 'src/overmark_anchor.dart';
export 'src/overmark_announcement.dart';
export 'src/overmark_announcement_config.dart';
export 'src/overmark_announcement_storage.dart';
export 'src/overmark_beacon.dart';
export 'src/overmark_checklist.dart';
export 'src/overmark_config.dart';
export 'src/overmark_controller.dart' show OvermarkController;
export 'src/overmark_event.dart';
export 'src/overmark_keys.dart';
export 'src/overmark_launcher.dart'
    show OvermarkLauncherEntry, OvermarkLauncherButton;
export 'src/overmark_outcome.dart';
export 'src/overmark_scope.dart';
export 'src/overmark_step.dart';
export 'src/overmark_storage.dart';
export 'src/overmark_theme.dart';
export 'src/overmark_whats_new.dart';
export 'src/widgets/overmark_card.dart';
