import 'dart:async';

import 'flutter_material.dart';
import 'overmark.dart';
import 'overmark_config.dart';
import 'overmark_outcome.dart';
import 'overmark_progress.dart';
import 'overmark_scope.dart';
import 'overmark_step.dart';
import 'overmark_storage.dart';
import 'overmark_theme.dart';

/// A guide the user can start from `Overmark.showLauncher` or an
/// [OvermarkLauncherButton].
@immutable
class OvermarkLauncherEntry {
  /// Creates a launcher entry. Give it [steps] to run a tour, [onSelected]
  /// for anything else, or both (then [onSelected] runs first).
  const OvermarkLauncherEntry({
    required this.title,
    this.description,
    this.icon,
    this.steps,
    this.onSelected,
    this.tourId,
  }) : assert(
          steps != null || onSelected != null,
          'Give the entry steps, onSelected, or both.',
        );

  /// Name of the guide.
  final String title;

  /// One line about what it shows.
  final String? description;

  /// Leading icon.
  final IconData? icon;

  /// The tour to run.
  final List<OvermarkStep>? steps;

  /// Runs when the entry is picked, before [steps].
  final FutureOr<void> Function(BuildContext context)? onSelected;

  /// When set, the entry shows a "Seen" badge once this tour has been
  /// recorded in storage, and finishing the tour here records it. Use the
  /// same id as the `showOnce` call for that tour, so a tour seen at first
  /// run shows as seen here.
  final String? tourId;
}

/// Opens a sheet listing [entries] and runs the one the user picks.
///
/// Prefer `Overmark.showLauncher`, which calls this.
Future<OvermarkOutcome> showOvermarkLauncher(
  BuildContext context, {
  required List<OvermarkLauncherEntry> entries,
  String? title,
  OvermarkStorage? storage,
  OvermarkTheme? theme,
  OvermarkLabels? labels,
  OvermarkConfig? config,
}) async {
  if (entries.isEmpty || !context.mounted) return OvermarkOutcome.notShown;
  final OvermarkScope? scope = OvermarkScope.maybeOf(context);
  final OvermarkStorage store =
      storage ?? scope?.storage ?? overmarkSessionStorage;
  final OvermarkLabels resolvedLabels =
      labels ?? scope?.labels ?? const OvermarkLabels();

  final List<bool> seen = <bool>[
    for (final OvermarkLauncherEntry entry in entries)
      entry.tourId != null && await store.hasShown(entry.tourId!),
  ];
  if (!context.mounted) return OvermarkOutcome.notShown;

  final OvermarkLauncherEntry? picked =
      await showModalBottomSheet<OvermarkLauncherEntry>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) => _LauncherSheet(
      title: title ?? resolvedLabels.launcherTitle,
      entries: entries,
      seen: seen,
      seenLabel: resolvedLabels.seen,
    ),
  );
  if (picked == null || !context.mounted) return OvermarkOutcome.notShown;

  final onSelected = picked.onSelected;
  if (onSelected != null) {
    await onSelected(context);
    if (!context.mounted) return OvermarkOutcome.notShown;
  }
  final List<OvermarkStep>? steps = picked.steps;
  if (steps == null || steps.isEmpty) return OvermarkOutcome.notShown;

  // Let the sheet finish sliding away so it does not cover the first hole.
  await Future<void>.delayed(const Duration(milliseconds: 250));
  if (!context.mounted) return OvermarkOutcome.notShown;

  final OvermarkOutcome outcome = await Overmark.show(
    context,
    steps: steps,
    theme: theme,
    labels: labels,
    config: config,
  );
  final String? tourId = picked.tourId;
  if (tourId != null && outcome == OvermarkOutcome.completed) {
    await store.markShown(tourId);
  }
  return outcome;
}

class _LauncherSheet extends StatelessWidget {
  const _LauncherSheet({
    required this.title,
    required this.entries,
    required this.seen,
    required this.seenLabel,
  });

  final String title;
  final List<OvermarkLauncherEntry> entries;
  final List<bool> seen;
  final String seenLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              itemCount: entries.length,
              itemBuilder: (BuildContext context, int index) {
                final OvermarkLauncherEntry entry = entries[index];
                return ListTile(
                  minVerticalPadding: 12,
                  leading: entry.icon == null
                      ? null
                      : Icon(entry.icon, color: colors.primary),
                  title: Text(entry.title),
                  subtitle: entry.description == null
                      ? null
                      : Text(entry.description!),
                  trailing: seen[index]
                      ? _SeenBadge(label: seenLabel)
                      : const Icon(Icons.play_circle_outline_rounded),
                  onTap: () => Navigator.of(context).pop(entry),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SeenBadge extends StatelessWidget {
  const _SeenBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colors.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// A help button that opens the launcher, so users can start guides
/// themselves.
///
/// ```dart
/// AppBar(
///   actions: <Widget>[
///     OvermarkLauncherButton(entries: guides),
///   ],
/// )
/// ```
class OvermarkLauncherButton extends StatelessWidget {
  /// Creates a help button for [entries].
  const OvermarkLauncherButton({
    required this.entries,
    this.icon = const Icon(Icons.help_outline_rounded),
    this.tooltip,
    this.title,
    this.storage,
    this.theme,
    this.labels,
    this.config,
    this.onOutcome,
    super.key,
  });

  /// Guides to list.
  final List<OvermarkLauncherEntry> entries;

  /// The button's icon.
  final Widget icon;

  /// Tooltip and screen-reader label. Defaults to the launcher title.
  final String? tooltip;

  /// Heading of the sheet. Defaults to [OvermarkLabels.launcherTitle].
  final String? title;

  /// See `Overmark.showLauncher`.
  final OvermarkStorage? storage;

  /// See `Overmark.showLauncher`.
  final OvermarkTheme? theme;

  /// See `Overmark.showLauncher`.
  final OvermarkLabels? labels;

  /// See `Overmark.showLauncher`.
  final OvermarkConfig? config;

  /// Called with how the picked tour ended.
  final ValueChanged<OvermarkOutcome>? onOutcome;

  @override
  Widget build(BuildContext context) {
    final OvermarkLabels resolvedLabels = labels ??
        OvermarkScope.maybeOf(context)?.labels ??
        const OvermarkLabels();
    return IconButton(
      icon: icon,
      tooltip: tooltip ?? title ?? resolvedLabels.launcherTitle,
      onPressed: () async {
        final OvermarkOutcome outcome = await Overmark.showLauncher(
          context,
          entries: entries,
          title: title,
          storage: storage,
          theme: theme,
          labels: labels,
          config: config,
        );
        onOutcome?.call(outcome);
      },
    );
  }
}
