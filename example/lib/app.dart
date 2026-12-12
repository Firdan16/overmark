// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:overmark/overmark.dart';
import 'package:overmark_prefs/overmark_prefs.dart';

import 'shell/home_page.dart';
import 'theme/still_theme.dart';

/// Still — a quiet focus timer used to demo Overmark.
class OvermarkExampleApp extends StatefulWidget {
  const OvermarkExampleApp({super.key});

  @override
  State<OvermarkExampleApp> createState() => _OvermarkExampleAppState();
}

class _OvermarkExampleAppState extends State<OvermarkExampleApp> {
  ThemeMode _mode = ThemeMode.light;

  // One place for what every tour and announcement shares.
  final PrefsOvermarkStorage _storage = PrefsOvermarkStorage();
  final PrefsOvermarkAnnouncementStorage _announcementStorage =
      PrefsOvermarkAnnouncementStorage();

  @override
  Widget build(BuildContext context) {
    return OvermarkScope(
      storage: _storage,
      announcementStorage: _announcementStorage,
      // A tour or announcement asked for while another is up waits its turn.
      whenBusy: OvermarkWhenBusy.queue,
      child: MaterialApp(
        title: 'Still',
        debugShowCheckedModeBanner: false,
        themeMode: _mode,
        theme: buildStillTheme(Brightness.light),
        darkTheme: buildStillTheme(Brightness.dark),
        home: HomePage(
          onToggleBrightness: () => setState(() {
            _mode = _mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
          }),
        ),
      ),
    );
  }
}
