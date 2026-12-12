// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:overmark_example/lab/widget_announcement_demo.dart';

void main() {
  test('demo announcement describes ready Android and iOS widgets', () {
    final announcement = buildWidgetAnnouncement();

    expect(announcement.id, 'still-widgets-ready-v1');
    expect(announcement.items, hasLength(2));
    expect(announcement.items[0].category, 'Android');
    expect(announcement.items[1].category, 'iOS');
    expect(announcement.items.every((item) => item.badge == 'Ready'), isTrue);
  });

  testWidgets('launcher invokes its callback', (WidgetTester tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WidgetAnnouncementLauncher(
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Widgets are ready'));
    expect(tapped, isTrue);
  });
}
