/// Persistence seam for once-only announcements.
abstract interface class OvermarkAnnouncementStorage {
  /// Returns whether [announcementId] has already been shown.
  Future<bool> hasShown(String announcementId);

  /// Records [announcementId] as shown.
  Future<void> markShown(String announcementId);
}

/// In-memory storage suitable for one app session and tests.
class InMemoryOvermarkAnnouncementStorage
    implements OvermarkAnnouncementStorage {
  final Set<String> _shown = <String>{};

  @override
  Future<bool> hasShown(String announcementId) async =>
      _shown.contains(announcementId);

  @override
  Future<void> markShown(String announcementId) async {
    _shown.add(announcementId);
  }
}
