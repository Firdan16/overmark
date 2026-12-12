/// `shared_preferences` storage for Overmark.
///
/// ```dart
/// OvermarkScope(
///   storage: PrefsOvermarkStorage(),
///   announcementStorage: PrefsOvermarkAnnouncementStorage(),
///   child: MaterialApp(home: const HomePage()),
/// )
/// ```
library;

import 'package:overmark/overmark.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers shown tours in `shared_preferences`, so `Overmark.showOnce`
/// runs a tour once per install instead of once per launch.
///
/// It also implements `OvermarkForgetfulStorage`, so checklists can reset
/// and beacons can come back.
class PrefsOvermarkStorage implements OvermarkForgetfulStorage {
  /// Stores each tour under [prefix] followed by its id.
  ///
  /// The default prefix matches the adapter the Overmark example app used
  /// before this package existed, so flags written by it are kept.
  PrefsOvermarkStorage({this.prefix = 'overmark_'});

  /// Prepended to every tour id to form the preference key.
  final String prefix;

  String _key(String tourId) => '$prefix$tourId';

  @override
  Future<bool> hasShown(String tourId) async =>
      (await SharedPreferences.getInstance()).getBool(_key(tourId)) ?? false;

  @override
  Future<void> markShown(String tourId) async {
    await (await SharedPreferences.getInstance()).setBool(_key(tourId), true);
  }

  /// Forgets [tourId], so `showOnce` shows it again.
  Future<void> reset(String tourId) async {
    await (await SharedPreferences.getInstance()).remove(_key(tourId));
  }

  @override
  Future<void> forget(String id) => reset(id);
}

/// Remembers shown announcements in `shared_preferences`.
class PrefsOvermarkAnnouncementStorage implements OvermarkAnnouncementStorage {
  /// Stores each announcement under [prefix] followed by its id.
  PrefsOvermarkAnnouncementStorage({this.prefix = 'overmark_announcement_'});

  /// Prepended to every announcement id to form the preference key.
  final String prefix;

  String _key(String id) => '$prefix$id';

  @override
  Future<bool> hasShown(String announcementId) async =>
      (await SharedPreferences.getInstance()).getBool(_key(announcementId)) ??
      false;

  @override
  Future<void> markShown(String announcementId) async {
    await (await SharedPreferences.getInstance())
        .setBool(_key(announcementId), true);
  }

  /// Forgets [announcementId], so `showAnnouncementOnce` shows it again.
  Future<void> reset(String announcementId) async {
    await (await SharedPreferences.getInstance()).remove(_key(announcementId));
  }
}
