// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';

OvermarkAnnouncement _announcement({WidgetBuilder? builder}) {
  return OvermarkAnnouncement(
    id: 'widgets-v1',
    title: 'Widgets are ready',
    message: 'Keep your focus visible.',
    items: <OvermarkAnnouncementItem>[
      OvermarkAnnouncementItem(
        id: 'android',
        title: 'Home screen widget',
        description: 'A quick view.',
        category: 'Android',
        badge: 'Ready',
        metadata: const <String>['Home screen'],
        builder: builder,
      ),
      const OvermarkAnnouncementItem(
        id: 'ios',
        title: 'WidgetKit widget',
        description: 'A quick view for iPhone.',
        category: 'iOS',
        badge: 'Ready',
      ),
    ],
  );
}

Widget _app() {
  return const MaterialApp(
    home: Scaffold(body: SizedBox.expand()),
  );
}

BuildContext _contextOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold));

void main() {
  testWidgets('shows announcement content and completes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    final Future<OvermarkAnnouncementOutcome> announcement =
        Overmark.showAnnouncement(
      _contextOf(tester),
      announcement: _announcement(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Widgets are ready'), findsOneWidget);
    expect(find.text('Home screen widget'), findsOneWidget);
    expect(find.text('Android'), findsOneWidget);
    expect(find.text('Ready'), findsNWidgets(2));

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(
      await announcement,
      OvermarkAnnouncementOutcome.completed,
    );
  });

  testWidgets('once-only storage prevents a second presentation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    final storage = InMemoryOvermarkAnnouncementStorage();

    final first = Overmark.showAnnouncementOnce(
      _contextOf(tester),
      announcement: _announcement(),
      storage: storage,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(await first, OvermarkAnnouncementOutcome.completed);
    expect(
      await Overmark.showAnnouncementOnce(
        _contextOf(tester),
        announcement: _announcement(),
        storage: storage,
      ),
      OvermarkAnnouncementOutcome.notShown,
    );
  });

  testWidgets('custom visual remains bounded', (WidgetTester tester) async {
    await tester.pumpWidget(_app());
    final Future<OvermarkAnnouncementOutcome> announcement =
        Overmark.showAnnouncement(
      _contextOf(tester),
      announcement: _announcement(
        builder: (context) => const ColoredBox(color: Colors.green),
      ),
    );
    await tester.pumpAndSettle();

    final customVisual = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == Colors.green,
    );
    expect(customVisual, findsOneWidget);
    expect(tester.getSize(customVisual), const Size(64, 64));

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await announcement, OvermarkAnnouncementOutcome.completed);
  });

  test('rejects empty and duplicate announcement content', () {
    expect(
      () => OvermarkAnnouncement(
        id: '',
        title: 'Title',
        message: 'Message',
        items: const <OvermarkAnnouncementItem>[],
      ),
      throwsArgumentError,
    );

    expect(
      () => OvermarkAnnouncement(
        id: 'id',
        title: 'Title',
        message: 'Message',
        items: const <OvermarkAnnouncementItem>[
          OvermarkAnnouncementItem(
            id: 'same',
            title: 'One',
            description: 'Description',
          ),
          OvermarkAnnouncementItem(
            id: 'same',
            title: 'Two',
            description: 'Description',
          ),
        ],
      ),
      throwsArgumentError,
    );
  });
}
