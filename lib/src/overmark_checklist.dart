import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;

import 'flutter_material.dart';
import 'overmark.dart';
import 'overmark_config.dart';
import 'overmark_outcome.dart';
import 'overmark_progress.dart';
import 'overmark_scope.dart';
import 'overmark_step.dart';
import 'overmark_storage.dart';
import 'overmark_theme.dart';

/// Runs when the user opens a checklist item, before its tour (if any).
typedef OvermarkChecklistAction = FutureOr<void> Function(BuildContext context);

/// One task on an [OvermarkChecklist].
@immutable
class OvermarkChecklistItem {
  /// Creates a checklist task.
  ///
  /// When the user taps the item, [onStart] runs first (switch a tab, open a
  /// screen), then the tour in [steps]. If the tour ends `completed`, the
  /// item is ticked. Items without [steps] are ticked by the app with
  /// [OvermarkChecklistController.complete] when the real task is done.
  const OvermarkChecklistItem({
    required this.id,
    required this.title,
    this.description,
    this.icon,
    this.steps,
    this.onStart,
  });

  /// Names the item in storage.
  final String id;

  /// What to do, as a short imperative ("Start your first session").
  final String title;

  /// One line of extra context.
  final String? description;

  /// Optional leading icon shown while the item is not done.
  final IconData? icon;

  /// A tour that teaches the task. Completing it ticks the item.
  final List<OvermarkStep>? steps;

  /// Work to do before the tour, or instead of it.
  final OvermarkChecklistAction? onStart;
}

/// Holds which items of a checklist are done, and lets the app tick items
/// from anywhere (for example when the user really finishes the task).
///
/// ```dart
/// final checklist = OvermarkChecklistController(
///   id: 'onboarding',
///   storage: PrefsOvermarkStorage(),
/// );
///
/// // Somewhere else in the app:
/// checklist.complete('first_session');
/// ```
///
/// Pass [storage] when you call [complete] before the checklist widget is
/// built; otherwise the widget hands over [OvermarkScope.storage] when it
/// mounts, and without either progress lasts for this app launch.
class OvermarkChecklistController extends ChangeNotifier {
  /// Creates a controller for the checklist named [id].
  OvermarkChecklistController({required this.id, this.storage});

  /// Names the checklist in storage.
  final String id;

  /// Where progress is kept. See the class docs for the fallbacks.
  final OvermarkStorage? storage;

  OvermarkStorage? _scopeStorage;
  List<String> _itemIds = const <String>[];
  final Set<String> _done = <String>{};
  bool _loaded = false;
  int _loads = 0;
  bool _disposed = false;

  OvermarkStorage get _store =>
      storage ?? _scopeStorage ?? overmarkSessionStorage;

  /// Whether progress has been read from storage.
  bool get isLoaded => _loaded;

  /// Ids of the items the checklist shows, in order.
  List<String> get itemIds => _itemIds;

  /// Whether [itemId] is done.
  bool isDone(String itemId) => _done.contains(itemId);

  /// How many of [itemIds] are done.
  int get doneCount => _itemIds.where(_done.contains).length;

  /// How many items the checklist shows.
  int get total => _itemIds.length;

  /// Whether every item is done (false for an empty checklist).
  bool get isComplete => _itemIds.isNotEmpty && doneCount == total;

  /// Called by [OvermarkChecklist]; tells the controller what it shows and
  /// which storage the surrounding scope offers.
  void attach({required List<String> itemIds, OvermarkStorage? scopeStorage}) {
    final bool storageChanged = storage == null &&
        scopeStorage != null &&
        scopeStorage != _scopeStorage;
    if (storageChanged) _scopeStorage = scopeStorage;
    final bool itemsChanged = !listEquals(itemIds, _itemIds);
    _itemIds = List<String>.unmodifiable(itemIds);
    if (storageChanged || itemsChanged || !_loaded) {
      unawaited(reload());
    }
  }

  /// Reads progress from storage again, for example after it was reset
  /// somewhere else.
  Future<void> reload() async {
    final int load = ++_loads;
    final List<String> ids = _itemIds;
    final OvermarkStorage store = _store;
    final Set<String> done = <String>{};
    for (final String itemId in ids) {
      if (await store.hasShown(overmarkChecklistKey(id, itemId))) {
        done.add(itemId);
      }
    }
    if (_disposed || load != _loads) return;
    _done
      ..removeWhere(ids.contains)
      ..addAll(done);
    _loaded = true;
    notifyListeners();
  }

  /// Ticks [itemId] and remembers it.
  Future<void> complete(String itemId) async {
    if (_done.add(itemId)) notifyListeners();
    await _store.markShown(overmarkChecklistKey(id, itemId));
  }

  /// Unticks every item. Needs an [OvermarkForgetfulStorage] (the in-memory
  /// default and `overmark_prefs` both are); with another storage only this
  /// controller forgets, and the items come back ticked on the next launch.
  Future<void> reset() async {
    final OvermarkStorage store = _store;
    final List<String> ids = <String>{..._itemIds, ..._done}.toList();
    _done.clear();
    notifyListeners();
    if (store is OvermarkForgetfulStorage) {
      for (final String itemId in ids) {
        await store.forget(overmarkChecklistKey(id, itemId));
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// An onboarding checklist: a short list of tasks with progress, where each
/// task can start a tour or send the user to the real feature.
///
/// ```dart
/// OvermarkChecklist(
///   id: 'onboarding',
///   title: 'Get started',
///   items: <OvermarkChecklistItem>[
///     OvermarkChecklistItem(
///       id: 'tour',
///       title: 'Take the two-minute tour',
///       steps: homeTour,
///     ),
///     const OvermarkChecklistItem(
///       id: 'first_session',
///       title: 'Start your first session',
///       description: 'Ticks itself when you press Start.',
///     ),
///   ],
/// )
/// ```
///
/// Give it a [controller] to tick items from elsewhere in the app;
/// otherwise pass an [id] and it makes its own.
class OvermarkChecklist extends StatefulWidget {
  /// Creates a checklist. Pass exactly one of [id] and [controller].
  const OvermarkChecklist({
    required this.items,
    this.id,
    this.controller,
    this.title,
    this.storage,
    this.theme,
    this.labels,
    this.config,
    this.onAllDone,
    this.hideWhenDone = false,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 8),
    this.backgroundColor,
    this.accentColor,
    this.radius = 16,
    super.key,
  }) : assert(
          (id == null) != (controller == null),
          'Pass exactly one of id or controller.',
        );

  /// Tasks, in the order they should be done.
  final List<OvermarkChecklistItem> items;

  /// Names the checklist in storage when no [controller] is given.
  final String? id;

  /// Shared progress, when the app ticks items itself.
  final OvermarkChecklistController? controller;

  /// Heading above the progress bar.
  final String? title;

  /// Where progress is kept when no [controller] is given. Falls back to
  /// [OvermarkScope.storage].
  final OvermarkStorage? storage;

  /// Look of the items' tours. Falls back to [OvermarkScope.theme].
  final OvermarkTheme? theme;

  /// Copy of the items' tours and the progress line. Falls back to
  /// [OvermarkScope.labels].
  final OvermarkLabels? labels;

  /// Behaviour of the items' tours. Falls back to [OvermarkScope.config].
  final OvermarkConfig? config;

  /// Called once when the last item is ticked while the checklist is shown.
  final VoidCallback? onAllDone;

  /// Whether to collapse to nothing once every item is done.
  final bool hideWhenDone;

  /// Space inside the card.
  final EdgeInsetsGeometry padding;

  /// Card colour. Defaults to the theme's surface container colour.
  final Color? backgroundColor;

  /// Colour of the progress bar and ticks. Defaults to the primary colour.
  final Color? accentColor;

  /// Card corner radius.
  final double radius;

  @override
  State<OvermarkChecklist> createState() => _OvermarkChecklistState();
}

class _OvermarkChecklistState extends State<OvermarkChecklist> {
  OvermarkChecklistController? _own;
  bool _wasComplete = false;
  bool _running = false;

  OvermarkChecklistController get _controller => widget.controller ?? _own!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _own = OvermarkChecklistController(
        id: widget.id!,
        storage: widget.storage,
      );
    }
    _controller.addListener(_changed);
    overmarkProgressEpoch.addListener(_reload);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attach();
  }

  @override
  void didUpdateWidget(covariant OvermarkChecklist oldWidget) {
    super.didUpdateWidget(oldWidget);
    final OvermarkChecklistController oldController =
        oldWidget.controller ?? _own!;
    if (widget.controller != oldWidget.controller ||
        widget.id != oldWidget.id ||
        widget.storage != oldWidget.storage) {
      oldController.removeListener(_changed);
      if (widget.controller == null) {
        if (_own == null ||
            _own!.id != widget.id ||
            _own!.storage != widget.storage) {
          _own?.dispose();
          _own = OvermarkChecklistController(
            id: widget.id!,
            storage: widget.storage,
          );
        }
      } else {
        _own?.dispose();
        _own = null;
      }
      _controller.addListener(_changed);
      _wasComplete = false;
    }
    _attach();
  }

  void _attach() {
    _controller.attach(
      itemIds: <String>[for (final item in widget.items) item.id],
      scopeStorage: OvermarkScope.maybeOf(context)?.storage,
    );
  }

  @override
  void dispose() {
    overmarkProgressEpoch.removeListener(_reload);
    _controller.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  void _reload() => unawaited(_controller.reload());

  void _changed() {
    if (!mounted) return;
    final OvermarkChecklistController c = _controller;
    final bool complete = c.isLoaded && c.isComplete;
    // Only a tick seen on screen celebrates; loading an already finished
    // checklist does not.
    final bool justFinished = complete && !_wasComplete && _seenIncomplete;
    if (c.isLoaded && !c.isComplete) _seenIncomplete = true;
    _wasComplete = complete;
    setState(() {});
    if (justFinished) widget.onAllDone?.call();
  }

  bool _seenIncomplete = false;

  Future<void> _open(OvermarkChecklistItem item) async {
    if (_running) return;
    _running = true;
    try {
      final OvermarkChecklistAction? onStart = item.onStart;
      if (onStart != null) {
        await onStart(context);
        if (!mounted) return;
      }
      final List<OvermarkStep>? steps = item.steps;
      if (steps == null || steps.isEmpty) return;
      final OvermarkOutcome outcome = await Overmark.show(
        context,
        steps: steps,
        theme: widget.theme,
        labels: widget.labels,
        config: widget.config,
      );
      if (outcome == OvermarkOutcome.completed) {
        await _controller.complete(item.id);
      }
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final OvermarkChecklistController c = _controller;
    if (!c.isLoaded) return const SizedBox.shrink();
    if (widget.hideWhenDone && c.isComplete) return const SizedBox.shrink();

    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color accent = widget.accentColor ?? colors.primary;
    final OvermarkLabels labels = widget.labels ??
        OvermarkScope.maybeOf(context)?.labels ??
        const OvermarkLabels();
    final String progress = labels.checklist(c.doneCount, c.total);

    return Material(
      color: widget.backgroundColor ?? colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(widget.radius),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: widget.padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (widget.title != null)
              Semantics(
                container: true,
                header: true,
                child: Text(widget.title!, style: theme.textTheme.titleMedium),
              ),
            if (widget.title != null) const SizedBox(height: 6),
            Semantics(
              // Its own node, so the live region reads only the count.
              container: true,
              liveRegion: true,
              child: Text(
                progress,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: c.total == 0 ? 0 : c.doneCount / c.total,
                  minHeight: 6,
                  color: accent,
                  backgroundColor: accent.withAlpha(40),
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final OvermarkChecklistItem item in widget.items)
              _ChecklistRow(
                item: item,
                done: c.isDone(item.id),
                accent: accent,
                onTap: item.steps != null || item.onStart != null
                    ? () => unawaited(_open(item))
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.item,
    required this.done,
    required this.accent,
    required this.onTap,
  });

  final OvermarkChecklistItem item;
  final bool done;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final IconData icon = done
        ? Icons.check_circle_rounded
        : (item.icon ?? Icons.radio_button_unchecked_rounded);

    return Semantics(
      container: true,
      checked: done,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: <Widget>[
                Icon(
                  icon,
                  size: 22,
                  color: done ? accent : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color:
                              done ? colors.onSurfaceVariant : colors.onSurface,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (item.description != null)
                        Text(
                          item.description!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (onTap != null && !done)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
