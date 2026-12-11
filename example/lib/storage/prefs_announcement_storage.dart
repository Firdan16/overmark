import 'package:overmark/overmark.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrefsAnnouncementStorage implements OvermarkAnnouncementStorage {
  String _key(String id) => 'overmark_announcement_$id';

  @override
  Future<bool> hasShown(String announcementId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(announcementId)) ?? false;
  }

  @override
  Future<void> markShown(String announcementId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(announcementId), true);
  }

  Future<void> reset(String announcementId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(announcementId));
  }
}
