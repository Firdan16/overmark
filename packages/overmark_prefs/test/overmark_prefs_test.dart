import 'package:flutter_test/flutter_test.dart';
import 'package:overmark_prefs/overmark_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('tours are remembered and can be reset', () async {
    final PrefsOvermarkStorage storage = PrefsOvermarkStorage();
    expect(await storage.hasShown('home'), isFalse);

    await storage.markShown('home');
    expect(await storage.hasShown('home'), isTrue);
    expect(
      (await SharedPreferences.getInstance()).getBool('overmark_home'),
      isTrue,
    );

    await storage.reset('home');
    expect(await storage.hasShown('home'), isFalse);
  });

  test('announcements use their own keys', () async {
    final PrefsOvermarkAnnouncementStorage announcements =
        PrefsOvermarkAnnouncementStorage();
    final PrefsOvermarkStorage tours = PrefsOvermarkStorage();

    await announcements.markShown('home');
    expect(await announcements.hasShown('home'), isTrue);
    expect(await tours.hasShown('home'), isFalse);

    await announcements.reset('home');
    expect(await announcements.hasShown('home'), isFalse);
  });

  test('a custom prefix keeps flags apart', () async {
    await PrefsOvermarkStorage(prefix: 'user1.').markShown('tour');
    expect(
        await PrefsOvermarkStorage(prefix: 'user2.').hasShown('tour'), isFalse);
    expect(
        await PrefsOvermarkStorage(prefix: 'user1.').hasShown('tour'), isTrue);
  });

  test('forget is reset, for checklists and beacons', () async {
    final PrefsOvermarkStorage storage = PrefsOvermarkStorage();
    await storage.markShown('beacon:x');
    await storage.forget('beacon:x');
    expect(await storage.hasShown('beacon:x'), isFalse);
  });
}
