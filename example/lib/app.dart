// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
    );
  }
}
