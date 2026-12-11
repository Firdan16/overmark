// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';

const OvermarkConfig _fastReady = OvermarkConfig(
  readinessTimeout: Duration(milliseconds: 80),
  readinessInterval: Duration(milliseconds: 20),
);

Widget _app(GlobalKey anchor) {
  return MaterialApp(
    home: Scaffold(
      body: Center(child: SizedBox(key: anchor, width: 120, height: 48)),
    ),
  );
}

BuildContext _contextOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold));

Future<void> _pumpReady(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('two show() calls in the same frame run one tour', (
    WidgetTester tester,
  ) async {
    final GlobalKey anchor = GlobalKey();
    await tester.pumpWidget(_app(anchor));
    final BuildContext context = _contextOf(tester);
    final List<OvermarkStep> steps = <OvermarkStep>[
      OvermarkStep(anchorKey: anchor, title: 'Only once'),
    ];

    final Future<OvermarkOutcome> first =
        Overmark.show(context, steps: steps, config: _fastReady);
    final Future<OvermarkOutcome> second =
        Overmark.show(context, steps: steps, config: _fastReady);
    await _pumpReady(tester);

    expect(await second, OvermarkOutcome.notShown);
    expect(find.byKey(OvermarkKeys.card), findsOneWidget);

    await tester.tap(find.byKey(OvermarkKeys.next));
    await tester.pumpAndSettle();
    expect(await first, OvermarkOutcome.completed);
    expect(Overmark.isShowing, isFalse);
  });

  testWidgets('a racing showOnce does not mark a tour it never showed', (
    WidgetTester tester,
  ) async {
    final GlobalKey anchor = GlobalKey();
    await tester.pumpWidget(_app(anchor));
    final BuildContext context = _contextOf(tester);
    final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();

    final Future<OvermarkOutcome> first = Overmark.show(
      context,
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'A')],
      config: _fastReady,
    );
    final Future<OvermarkOutcome> second = Overmark.showOnce(
      context,
      tourId: 'later',
      storage: storage,
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'B')],
      config: _fastReady,
    );
    await _pumpReady(tester);

    expect(await second, OvermarkOutcome.notShown);
    expect(await storage.hasShown('later'), isFalse);

    await tester.tap(find.byKey(OvermarkKeys.next));
    await tester.pumpAndSettle();
    expect(await first, OvermarkOutcome.completed);
  });

  testWidgets('an onEvent that throws is reported, not fatal', (
    WidgetTester tester,
  ) async {
    final GlobalKey anchor = GlobalKey();
    await tester.pumpWidget(_app(anchor));
    final List<OvermarkEventType> seen = <OvermarkEventType>[];

    final Future<OvermarkOutcome> run = Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Safe')],
      config: _fastReady,
      onEvent: (OvermarkEvent event) {
        seen.add(event.type);
        if (event.type == OvermarkEventType.tourStarted) {
          throw StateError('analytics is down');
        }
      },
    );
    await _pumpReady(tester);

    expect(tester.takeException(), isA<StateError>());
    expect(find.byKey(OvermarkKeys.card), findsOneWidget);

    await tester.tap(find.byKey(OvermarkKeys.next));
    await tester.pumpAndSettle();
    expect(await run, OvermarkOutcome.completed);
    expect(seen, <OvermarkEventType>[
      OvermarkEventType.tourStarted,
      OvermarkEventType.stepShown,
      OvermarkEventType.tourEnded,
    ]);
  });
}
