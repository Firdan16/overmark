// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';

import 'package:overmark_example/lab/event_log_sheet.dart';

/// Shows how an app drives its own tour in a widget test with [OvermarkKeys],
/// independent of the button labels.
void main() {
  testWidgets('drive a tour with OvermarkKeys and record its events', (
    WidgetTester tester,
  ) async {
    final GlobalKey search = GlobalKey();
    final GlobalKey start = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              SizedBox(key: search, width: 200, height: 48),
              SizedBox(key: start, width: 200, height: 48),
            ],
          ),
        ),
      ),
    );

    final List<OvermarkEvent> events = <OvermarkEvent>[];
    final Future<OvermarkOutcome> tour = Overmark.show(
      tester.element(find.byType(Scaffold)),
      labels: const OvermarkLabels(next: 'Lanjut', done: 'Selesai'),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: search, id: 'search', title: 'Search'),
        OvermarkStep(anchorKey: start, id: 'start', title: 'Start'),
      ],
      onEvent: events.add,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(OvermarkKeys.card), findsOneWidget);
    await tester.tap(find.byKey(OvermarkKeys.next));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(OvermarkKeys.next));
    await tester.pumpAndSettle();

    expect(await tour, OvermarkOutcome.completed);
    expect(
      events.map((OvermarkEvent e) => '${e.type.name}:${e.stepId}'),
      <String>[
        'tourStarted:search',
        'stepShown:search',
        'stepShown:start',
        'tourEnded:start',
      ],
    );
    expect(describeEvent(events.last), startsWith('step 2/2 (start)'));
    expect(describeEvent(events.last), contains('outcome: completed'));
  });

  testWidgets('0.4 style: scope defaults and anchor ids', (
    WidgetTester tester,
  ) async {
    final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
    var started = 0;
    await tester.pumpWidget(
      OvermarkScope(
        storage: storage,
        labels: const OvermarkLabels(done: 'Selesai'),
        child: MaterialApp(
          home: Scaffold(
            body: OvermarkAnchor(
              id: 'start',
              child: TextButton(
                onPressed: () => started++,
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      ),
    );

    final Future<OvermarkOutcome> tour = Overmark.showOnce(
      tester.element(find.byType(Scaffold)),
      tourId: 'first_run',
      steps: const <OvermarkStep>[
        OvermarkStep(
          anchorId: 'start',
          title: 'Start here',
          gate: OvermarkStepGate.action,
        ),
      ],
    );
    await tester.pumpAndSettle();

    // No completeAction call anywhere: tapping the anchor ends the step.
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(await tour, OvermarkOutcome.completed);
    expect(started, 1);
    expect(await storage.hasShown('first_run'), isTrue);
  });
}
