/// Remembers which tours have already been shown.
///
/// Overmark has no dependencies, so persistence is yours to provide. A
/// `shared_preferences` adapter is six lines:
///
/// ```dart
/// class PrefsOvermarkStorage implements OvermarkStorage {
///   @override
///   Future<bool> hasShown(String tourId) async =>
///       (await SharedPreferences.getInstance()).getBool('tour_$tourId') ?? false;
///
///   @override
///   Future<void> markShown(String tourId) async =>
///       (await SharedPreferences.getInstance()).setBool('tour_$tourId', true);
/// }
/// ```
abstract class OvermarkStorage {
  /// Whether the tour identified by [tourId] has run before.
  Future<bool> hasShown(String tourId);

  /// Records that the tour identified by [tourId] has run.
  Future<void> markShown(String tourId);
}

/// An [OvermarkStorage] that only remembers for the lifetime of the process.
///
/// This is the default used by `Overmark.showOnce`, which makes the tour run
/// once per app launch. Supply your own storage to make it once per install.
class InMemoryOvermarkStorage implements OvermarkStorage {
  /// Creates an empty in-memory store.
  InMemoryOvermarkStorage();

  final Set<String> _shown = <String>{};

  @override
  Future<bool> hasShown(String tourId) async => _shown.contains(tourId);

  @override
  Future<void> markShown(String tourId) async => _shown.add(tourId);

  /// Forgets every recorded tour, so they can run again.
  void reset() => _shown.clear();
}
