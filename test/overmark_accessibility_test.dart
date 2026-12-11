import 'dart:async';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';

const OvermarkConfig _fastReady = OvermarkConfig(
  readinessTimeout: Duration(milliseconds: 80),
  readinessInterval: Duration(milliseconds: 20),
);

Widget _app(
  List<GlobalKey> anchors, {
  Widget? extra,
  double textScale = 1,
}) {
  return MaterialApp(
    builder: (BuildContext context, Widget? child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      );
    },
    home: Scaffold(
      body: Column(
        children: <Widget>[
          for (final GlobalKey key in anchors)
            SizedBox(key: key, width: 120, height: 48),
          if (extra != null) extra,
        ],
      ),
    ),
  );
}

BuildContext _contextOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold));

/// Labels a screen reader can actually reach: the live semantics tree, not
/// the widgets (which `find.bySemanticsLabel` would still match when hidden).
List<String> _reachableLabels(WidgetTester tester) {
  final List<String> labels = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node.visitChildren((SemanticsNode child) {
      visit(child);
      return true;
    });
  }

  visit(tester
      .binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
  return labels;
}

/// Closes whatever tour is still open so the next test can start one.
Future<void> _closeTour(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _pumpReady(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

void main() {
  group('accessibility', () {
    testWidgets('card is one live region that reads progress and copy', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final GlobalKey first = GlobalKey();
      final GlobalKey second = GlobalKey();
      await tester.pumpWidget(_app(<GlobalKey>[first, second]));

      unawaited(
        Overmark.show(
          _contextOf(tester),
          steps: <OvermarkStep>[
            OvermarkStep(anchorKey: first, title: 'Search', message: 'Type'),
            OvermarkStep(anchorKey: second, title: 'Shelf'),
          ],
        ),
      );
      await _pumpReady(tester);

      expect(
        find.bySemanticsLabel('Step 1 of 2. Search. Type'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Step 1 of 2. Search. Type')),
        // isSemantics replaces this from Flutter 3.40; keep it for 3.27.
        // ignore: deprecated_member_use
        containsSemantics(isLiveRegion: true),
      );

      await tester.tap(find.byKey(OvermarkKeys.next));
      await _pumpReady(tester);
      expect(find.bySemanticsLabel('Step 2 of 2. Shelf'), findsOneWidget);

      await _closeTour(tester);
      handle.dispose();
    });

    testWidgets('controls are buttons and the dots are hidden', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final GlobalKey first = GlobalKey();
      final GlobalKey second = GlobalKey();
      await tester.pumpWidget(_app(<GlobalKey>[first, second]));

      unawaited(
        Overmark.show(
          _contextOf(tester),
          steps: <OvermarkStep>[
            OvermarkStep(anchorKey: first, title: 'One'),
            OvermarkStep(anchorKey: second, title: 'Two'),
          ],
        ),
      );
      await _pumpReady(tester);

      for (final Key key in <Key>[OvermarkKeys.next, OvermarkKeys.skip]) {
        expect(
          tester.getSemantics(find.byKey(key)),
          // isSemantics replaces this from Flutter 3.40; keep it for 3.27.
          // ignore: deprecated_member_use
          containsSemantics(isButton: true, hasTapAction: true),
          reason: '$key',
        );
      }
      expect(
        tester.getSize(find.byKey(OvermarkKeys.next)).height,
        greaterThanOrEqualTo(40),
      );

      await _closeTour(tester);
      handle.dispose();
    });

    testWidgets('the app behind a modal tour is hidden from screen readers', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final GlobalKey anchor = GlobalKey();
      await tester.pumpWidget(
        _app(<GlobalKey>[anchor], extra: const Text('Behind the scrim')),
      );
      expect(_reachableLabels(tester), contains('Behind the scrim'));

      unawaited(
        Overmark.show(
          _contextOf(tester),
          steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Hi')],
        ),
      );
      await _pumpReady(tester);

      expect(_reachableLabels(tester), isNot(contains('Behind the scrim')));
      expect(_reachableLabels(tester), contains('Guided tour'));

      await _closeTour(tester);
      handle.dispose();
    });

    testWidgets('an action step keeps the real control reachable', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final GlobalKey anchor = GlobalKey();
      final OvermarkController controller = OvermarkController();
      await tester.pumpWidget(
        _app(<GlobalKey>[],
            extra: Column(
              children: <Widget>[
                ElevatedButton(
                  key: anchor,
                  onPressed: controller.completeAction,
                  child: const Text('Start'),
                ),
              ],
            )),
      );

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        controller: controller,
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: anchor,
            title: 'Start a session',
            gate: OvermarkStepGate.action,
          ),
        ],
      );
      await _pumpReady(tester);

      expect(_reachableLabels(tester), contains('Start'));

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(await tour, OvermarkOutcome.completed);

      handle.dispose();
    });

    testWidgets('whisper mode never hides the app', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final GlobalKey anchor = GlobalKey();
      await tester.pumpWidget(
        _app(<GlobalKey>[anchor], extra: const Text('Still here')),
      );

      unawaited(
        Overmark.show(
          _contextOf(tester),
          config: const OvermarkConfig(
            pointerMode: OvermarkPointerMode.whisper,
          ),
          steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Tip')],
        ),
      );
      await _pumpReady(tester);

      expect(_reachableLabels(tester), contains('Still here'));

      await _closeTour(tester);
      handle.dispose();
    });

    testWidgets('controls stack instead of overflowing at 2x text', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final GlobalKey first = GlobalKey();
      final GlobalKey second = GlobalKey();
      final GlobalKey third = GlobalKey();
      await tester.pumpWidget(
        _app(<GlobalKey>[first, second, third], textScale: 2),
      );

      unawaited(
        Overmark.show(
          _contextOf(tester),
          labels: const OvermarkLabels(previous: 'Previous step'),
          steps: <OvermarkStep>[
            OvermarkStep(anchorKey: first, title: 'One'),
            OvermarkStep(
              anchorKey: second,
              title: 'A longer title that wraps',
              message: 'And a message long enough to need two lines.',
            ),
            OvermarkStep(anchorKey: third, title: 'Three'),
          ],
        ),
      );
      await _pumpReady(tester);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _pumpReady(tester);

      expect(tester.takeException(), isNull);
      expect(find.byKey(OvermarkKeys.previous), findsOneWidget);
      expect(find.byKey(OvermarkKeys.skip), findsOneWidget);
      expect(find.byKey(OvermarkKeys.next), findsOneWidget);
      await _closeTour(tester);
    });

    test('stepProgress placeholders can be reordered', () {
      const OvermarkLabels labels = OvermarkLabels(
        stepProgress: '{total} langkah, ini ke-{current}',
      );
      expect(labels.progress(1, 4), '4 langkah, ini ke-2');
    });
  });

  group('events', () {
    testWidgets('report start, steps, actions and the end', (
      WidgetTester tester,
    ) async {
      final GlobalKey first = GlobalKey();
      final GlobalKey missing = GlobalKey();
      final GlobalKey button = GlobalKey();
      final OvermarkController controller = OvermarkController();
      final List<OvermarkEvent> events = <OvermarkEvent>[];
      await tester.pumpWidget(
        _app(<GlobalKey>[first],
            extra: ElevatedButton(
              key: button,
              onPressed: controller.completeAction,
              child: const Text('Go'),
            )),
      );

      final Future<OvermarkOutcome> tour = Overmark.showOnce(
        _contextOf(tester),
        tourId: 'events_v1',
        controller: controller,
        config: _fastReady,
        onEvent: events.add,
        steps: <OvermarkStep>[
          OvermarkStep(anchorKey: first, id: 'intro', title: 'Intro'),
          OvermarkStep(anchorKey: missing, id: 'gone', title: 'Gone'),
          OvermarkStep(
            anchorKey: button,
            id: 'go',
            title: 'Go',
            gate: OvermarkStepGate.action,
          ),
        ],
      );
      await _pumpReady(tester);

      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await _pumpReady(tester);

      await tester.tap(find.byKey(button));
      await tester.pumpAndSettle();
      expect(await tour, OvermarkOutcome.completed);

      expect(
        events.map((OvermarkEvent e) => '${e.type.name}:${e.stepId}'),
        <String>[
          'tourStarted:intro',
          'stepShown:intro',
          'stepUnavailable:gone',
          'stepShown:go',
          'actionCompleted:go',
          'tourEnded:go',
        ],
      );
      expect(
          events.every((OvermarkEvent e) => e.tourId == 'events_v1'), isTrue);
      expect(events.last.outcome, OvermarkOutcome.completed);
      expect(events.last.elapsed, isNotNull);
      expect(events[4].elapsed, isNotNull);
    });

    testWidgets('a dismissed tour still reports its end', (
      WidgetTester tester,
    ) async {
      final GlobalKey anchor = GlobalKey();
      final List<OvermarkEvent> events = <OvermarkEvent>[];
      await tester.pumpWidget(_app(<GlobalKey>[anchor]));

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        onEvent: events.add,
        steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Only')],
      );
      await _pumpReady(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(await tour, OvermarkOutcome.dismissed);
      expect(events.last.type, OvermarkEventType.tourEnded);
      expect(events.last.outcome, OvermarkOutcome.dismissed);
    });
  });
}
