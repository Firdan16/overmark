import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';

Widget _app(List<GlobalKey> anchors, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: Column(
        children: <Widget>[
          for (final GlobalKey key in anchors)
            SizedBox(key: key, width: 120, height: 48),
        ],
      ),
    ),
  );
}

BuildContext _contextOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold));

void main() {
  testWidgets('walks through every step and completes', (
    WidgetTester tester,
  ) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First', message: 'Step one'),
        OvermarkStep(anchorKey: second, title: 'Second', message: 'Step two'),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('First'), findsOneWidget);
    expect(find.text('Step one'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
    // The skip control disappears on the last step.
    expect(find.text('Skip'), findsNothing);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(await tour, OvermarkOutcome.completed);
    expect(find.text('Second'), findsNothing);
  });

  testWidgets('skip ends the tour early', (WidgetTester tester) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First'),
        OvermarkStep(anchorKey: second, title: 'Second'),
      ],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(await tour, OvermarkOutcome.skipped);
  });

  testWidgets('system back closes the tour as dismissed', (
    WidgetTester tester,
  ) async {
    final GlobalKey anchor = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[anchor]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Only')],
    );
    await tester.pumpAndSettle();
    expect(find.text('Only'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(await tour, OvermarkOutcome.dismissed);
    expect(find.text('Only'), findsNothing);
  });

  testWidgets('tapping the scrim advances to the next step', (
    WidgetTester tester,
  ) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First'),
        OvermarkStep(anchorKey: second, title: 'Second'),
      ],
    );
    await tester.pumpAndSettle();

    // Bottom-left corner is scrim, well clear of the card and the spotlight.
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('steps without a mounted anchor are dropped', (
    WidgetTester tester,
  ) async {
    final GlobalKey mounted = GlobalKey();
    final GlobalKey orphan = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[mounted]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: orphan, title: 'Gone'),
        OvermarkStep(anchorKey: mounted, title: 'Here'),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Gone'), findsNothing);
    expect(find.text('Here'), findsOneWidget);
    // The only surviving step is also the last one.
    expect(find.text('Got it'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('a tour with no visible anchors never shows', (
    WidgetTester tester,
  ) async {
    final GlobalKey anchor = GlobalKey();
    final GlobalKey orphan = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[anchor]));

    final OvermarkOutcome outcome = await Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[OvermarkStep(anchorKey: orphan, title: 'Gone')],
    );

    expect(outcome, OvermarkOutcome.notShown);
    expect(find.text('Gone'), findsNothing);
  });

  testWidgets('showOnce runs once per tour id', (WidgetTester tester) async {
    final GlobalKey anchor = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[anchor]));
    final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();

    final Future<OvermarkOutcome> first = Overmark.showOnce(
      _contextOf(tester),
      tourId: 'home',
      storage: storage,
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Only')],
    );
    await tester.pumpAndSettle();
    expect(find.text('Only'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await first, OvermarkOutcome.completed);

    final OvermarkOutcome second = await Overmark.showOnce(
      _contextOf(tester),
      tourId: 'home',
      storage: storage,
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Only')],
    );
    await tester.pumpAndSettle();

    expect(second, OvermarkOutcome.notShown);
    expect(find.text('Only'), findsNothing);
  });

  testWidgets('labels and card builder are customisable', (
    WidgetTester tester,
  ) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      labels: const OvermarkLabels(
        next: 'Lanjut',
        skip: 'Lewati',
        done: 'Selesai',
      ),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First'),
        OvermarkStep(
          anchorKey: second,
          cardBuilder: (BuildContext context, OvermarkStepDetails details) {
            return TextButton(
              onPressed: details.next,
              child: Text('custom ${details.index} of ${details.stepCount}'),
            );
          },
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('custom 1 of 2'), findsOneWidget);
    expect(find.text('Selesai'), findsNothing);

    await tester.tap(find.text('custom 1 of 2'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('theme overrides reach the card', (WidgetTester tester) async {
    final GlobalKey anchor = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[anchor]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      theme: const OvermarkTheme(
        cardColor: Color(0xFF123456),
        titleStyle: TextStyle(fontSize: 33),
      ),
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Styled')],
    );
    await tester.pumpAndSettle();

    final Text title = tester.widget<Text>(find.text('Styled'));
    expect(title.style?.fontSize, 33);

    final Container card = tester.widget<Container>(
      find
          .ancestor(of: find.text('Styled'), matching: find.byType(Container))
          .first,
    );
    final BoxDecoration decoration = card.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF123456));

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('controller drives the tour from outside', (
    WidgetTester tester,
  ) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));
    final OvermarkController controller = OvermarkController();
    final List<int> seen = <int>[];

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      controller: controller,
      onStepChanged: seen.add,
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First'),
        OvermarkStep(anchorKey: second, title: 'Second'),
      ],
    );
    await tester.pumpAndSettle();

    expect(controller.isShowing, isTrue);
    expect(controller.stepCount, 2);

    controller.next();
    await tester.pumpAndSettle();
    expect(controller.currentStep, 1);
    expect(find.text('Second'), findsOneWidget);

    controller.previous();
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);

    controller.finish();
    await tester.pumpAndSettle();

    expect(await tour, OvermarkOutcome.completed);
    expect(controller.isShowing, isFalse);
    expect(seen, <int>[0, 1, 0]);
  });
}
