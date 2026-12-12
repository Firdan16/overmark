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

/// An [OvermarkStorage] that can also forget a single id.
///
/// Beacons and checklists use [forget] to show themselves again, for example
/// from a "Replay tips" setting. `InMemoryOvermarkStorage` and the
/// `overmark_prefs` storage implement it.
abstract interface class OvermarkForgetfulStorage implements OvermarkStorage {
  /// Forgets [id], so [hasShown] returns false for it again.
  Future<void> forget(String id);
}

/// An [OvermarkStorage] that only remembers for the lifetime of the process.
///
/// This is the default used by `Overmark.showOnce`, which makes the tour run
/// once per app launch. Supply your own storage to make it once per install.
class InMemoryOvermarkStorage implements OvermarkForgetfulStorage {
  /// Creates an empty in-memory store.
  InMemoryOvermarkStorage();

  final Set<String> _shown = <String>{};

  @override
  Future<bool> hasShown(String tourId) async => _shown.contains(tourId);

  @override
  Future<void> markShown(String tourId) async => _shown.add(tourId);

  @override
  Future<void> forget(String id) async => _shown.remove(id);

  /// Forgets every recorded tour, so they can run again.
  void reset() => _shown.clear();
}
