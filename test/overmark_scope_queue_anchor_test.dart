// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';

const OvermarkConfig _fastReady = OvermarkConfig(
  readinessTimeout: Duration(milliseconds: 80),
  readinessInterval: Duration(milliseconds: 20),
);

Widget _app({required Widget body, OvermarkScope Function(Widget)? scope}) {
  final Widget app = MaterialApp(home: Scaffold(body: body));
  return scope == null ? app : scope(app);
}

BuildContext _contextOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold));

Future<void> _pumpReady(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

OvermarkAnnouncement _note(String id, String title) {
  return OvermarkAnnouncement(
    id: id,
    title: title,
    message: 'Details.',
    items: const <OvermarkAnnouncementItem>[
      OvermarkAnnouncementItem(id: 'one', title: 'One', description: 'First.'),
    ],
  );
}

Future<void> _tapNext(WidgetTester tester) async {
  await tester.tap(find.byKey(OvermarkKeys.next));
  await tester.pumpAndSettle();
}

Widget _anchors(List<String> ids, {VoidCallback? onTap}) {
  return Column(
    children: <Widget>[
      for (final String id in ids)
        OvermarkAnchor(
          id: id,
          child: GestureDetector(
            onTap: onTap,
            child: SizedBox(width: 120, height: 48, child: Text('[$id]')),
          ),
        ),
    ],
  );
}

void main() {
  group('OvermarkAnchor', () {
    testWidgets('steps find anchors by id', (WidgetTester tester) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['a', 'b'])));

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        config: _fastReady,
        steps: const <OvermarkStep>[
          OvermarkStep(anchorId: 'a', title: 'First'),
          OvermarkStep(anchorId: 'b', title: 'Second'),
        ],
      );
      await _pumpReady(tester);
      expect(find.text('First'), findsOneWidget);
      await _tapNext(tester);
      expect(find.text('Second'), findsOneWidget);
      await _tapNext(tester);
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('an anchor mounted late is waited for', (
      WidgetTester tester,
    ) async {
      final ValueNotifier<bool> show = ValueNotifier<bool>(false);
      await tester.pumpWidget(
        _app(
          body: ValueListenableBuilder<bool>(
            valueListenable: show,
            builder: (BuildContext context, bool visible, _) =>
                visible ? _anchors(<String>['late']) : const SizedBox(),
          ),
        ),
      );

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        steps: const <OvermarkStep>[
          OvermarkStep(anchorId: 'late', title: 'Here now'),
        ],
      );
      await tester.pump(const Duration(milliseconds: 50));
      show.value = true;
      await _pumpReady(tester);
      expect(find.text('Here now'), findsOneWidget);
      await _tapNext(tester);
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('tapping the anchor completes its action step', (
      WidgetTester tester,
    ) async {
      var appTaps = 0;
      await tester.pumpWidget(
        _app(body: _anchors(<String>['go'], onTap: () => appTaps++)),
      );
      final List<OvermarkEventType> events = <OvermarkEventType>[];

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        config: _fastReady,
        onEvent: (OvermarkEvent e) => events.add(e.type),
        steps: const <OvermarkStep>[
          OvermarkStep(
            anchorId: 'go',
            title: 'Press it',
            gate: OvermarkStepGate.action,
          ),
        ],
      );
      await _pumpReady(tester);
      expect(find.byKey(OvermarkKeys.next), findsNothing);

      await tester.tap(find.text('[go]'));
      await tester.pumpAndSettle();

      expect(await tour, OvermarkOutcome.completed);
      expect(appTaps, 1, reason: 'the app still gets its own tap');
      expect(events, contains(OvermarkEventType.actionCompleted));
    });

    testWidgets('completesAction: false leaves the step waiting', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          body: const OvermarkAnchor(
            id: 'manual',
            completesAction: false,
            child: SizedBox(width: 120, height: 48, child: Text('[manual]')),
          ),
        ),
      );
      final OvermarkController controller = OvermarkController();

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        config: _fastReady,
        controller: controller,
        steps: const <OvermarkStep>[
          OvermarkStep(
            anchorId: 'manual',
            title: 'Wait for me',
            gate: OvermarkStepGate.action,
          ),
        ],
      );
      await _pumpReady(tester);
      await tester.tap(find.text('[manual]'));
      await tester.pumpAndSettle();
      expect(find.text('Wait for me'), findsOneWidget);

      controller.completeAction();
      await tester.pumpAndSettle();
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('a drag that starts on the anchor is not a tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['drag'])));
      final OvermarkController controller = OvermarkController();

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        config: _fastReady,
        controller: controller,
        steps: const <OvermarkStep>[
          OvermarkStep(
            anchorId: 'drag',
            title: 'Tap, do not drag',
            gate: OvermarkStepGate.action,
          ),
        ],
      );
      await _pumpReady(tester);
      await tester.drag(find.text('[drag]'), const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(find.text('Tap, do not drag'), findsOneWidget);

      controller.skip();
      await tester.pumpAndSettle();
      expect(await tour, OvermarkOutcome.skipped);
    });

    testWidgets('the registry forgets unmounted anchors', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['gone'])));
      expect(OvermarkAnchorRegistry.instance.contextOf('gone'), isNotNull);
      await tester.pumpWidget(_app(body: const SizedBox()));
      expect(OvermarkAnchorRegistry.instance.contextOf('gone'), isNull);
      expect(OvermarkAnchorRegistry.instance.ids, isNot(contains('gone')));
    });

    test('a step needs exactly one of anchorKey and anchorId', () {
      expect(
        () => OvermarkStep(title: 'x'),
        throwsAssertionError,
      );
      expect(
        () => OvermarkStep(anchorKey: GlobalKey(), anchorId: 'x', title: 'x'),
        throwsAssertionError,
      );
      expect(() => OvermarkFocus(), throwsAssertionError);
    });

    testWidgets('secondary focus can name an anchor too', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['main', 'side'])));
      const OvermarkFocus side = OvermarkFocus(anchorId: 'side');
      expect(side.resolveRect(), isNotNull);

      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        config: _fastReady,
        steps: const <OvermarkStep>[
          OvermarkStep(
            anchorId: 'main',
            title: 'With context',
            secondaryFocus: <OvermarkFocus>[side],
          ),
        ],
      );
      await _pumpReady(tester);
      await _tapNext(tester);
      expect(await tour, OvermarkOutcome.completed);
    });
  });

  group('OvermarkScope', () {
    testWidgets('provides labels unless the call passes its own', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          body: _anchors(<String>['s']),
          scope: (Widget child) => OvermarkScope(
            labels: const OvermarkLabels(done: 'Selesai'),
            config: _fastReady,
            child: child,
          ),
        ),
      );
      const List<OvermarkStep> steps = <OvermarkStep>[
        OvermarkStep(anchorId: 's', title: 'One'),
      ];

      Future<OvermarkOutcome> tour =
          Overmark.show(_contextOf(tester), steps: steps);
      await _pumpReady(tester);
      expect(find.text('Selesai'), findsOneWidget);
      await _tapNext(tester);
      await tour;

      tour = Overmark.show(
        _contextOf(tester),
        steps: steps,
        labels: const OvermarkLabels(done: 'Finish'),
      );
      await _pumpReady(tester);
      expect(find.text('Finish'), findsOneWidget);
      await _tapNext(tester);
      await tour;
    });

    testWidgets('provides storage to showOnce', (WidgetTester tester) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await tester.pumpWidget(
        _app(
          body: _anchors(<String>['s']),
          scope: (Widget child) => OvermarkScope(
            storage: storage,
            config: _fastReady,
            child: child,
          ),
        ),
      );

      final Future<OvermarkOutcome> tour = Overmark.showOnce(
        _contextOf(tester),
        tourId: 'scoped',
        steps: const <OvermarkStep>[OvermarkStep(anchorId: 's', title: 'Hi')],
      );
      await _pumpReady(tester);
      await _tapNext(tester);
      expect(await tour, OvermarkOutcome.completed);
      expect(await storage.hasShown('scoped'), isTrue);
    });

    testWidgets('provides announcement storage', (WidgetTester tester) async {
      final InMemoryOvermarkAnnouncementStorage storage =
          InMemoryOvermarkAnnouncementStorage();
      await tester.pumpWidget(
        _app(
          body: const SizedBox(),
          scope: (Widget child) =>
              OvermarkScope(announcementStorage: storage, child: child),
        ),
      );

      final Future<OvermarkAnnouncementOutcome> shown =
          Overmark.showAnnouncementOnce(
        _contextOf(tester),
        announcement: _note('news', 'News'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(await shown, isNot(OvermarkAnnouncementOutcome.notShown));
      expect(await storage.hasShown('news'), isTrue);
    });
  });

  group('queue', () {
    testWidgets('a queued tour runs after the current one', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['q'])));
      final BuildContext context = _contextOf(tester);

      final Future<OvermarkOutcome> first = Overmark.show(
        context,
        config: _fastReady,
        steps: const <OvermarkStep>[OvermarkStep(anchorId: 'q', title: 'A')],
      );
      final Future<OvermarkOutcome> second = Overmark.show(
        context,
        config: _fastReady,
        whenBusy: OvermarkWhenBusy.queue,
        steps: const <OvermarkStep>[OvermarkStep(anchorId: 'q', title: 'B')],
      );
      await _pumpReady(tester);
      expect(Overmark.queueLength, 1);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsNothing);

      await _tapNext(tester);
      await _pumpReady(tester);
      expect(await first, OvermarkOutcome.completed);
      expect(find.text('B'), findsOneWidget);

      await _tapNext(tester);
      expect(await second, OvermarkOutcome.completed);
      expect(Overmark.isBusy, isFalse);
    });

    testWidgets('higher priority goes first, ties keep call order', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['p'])));
      final BuildContext context = _contextOf(tester);
      final List<String> order = <String>[];

      Future<void> run(String title, int priority) async {
        await Overmark.show(
          context,
          config: _fastReady,
          whenBusy: OvermarkWhenBusy.queue,
          priority: priority,
          onEvent: (OvermarkEvent e) {
            if (e.type == OvermarkEventType.tourStarted) order.add(title);
          },
          steps: <OvermarkStep>[OvermarkStep(anchorId: 'p', title: title)],
        );
      }

      final List<Future<void>> runs = <Future<void>>[
        run('first', 0),
        run('low', 0),
        run('high', 5),
        run('low2', 0),
      ];
      for (int i = 0; i < 4; i++) {
        await _pumpReady(tester);
        await _tapNext(tester);
      }
      await Future.wait(runs);
      expect(order, <String>['first', 'high', 'low', 'low2']);
    });

    testWidgets('announcements wait behind tours and vice versa', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          body: _anchors(<String>['t']),
          scope: (Widget child) => OvermarkScope(
            whenBusy: OvermarkWhenBusy.queue,
            config: _fastReady,
            child: child,
          ),
        ),
      );
      final BuildContext context = _contextOf(tester);

      final Future<OvermarkOutcome> tour = Overmark.show(
        context,
        steps: const <OvermarkStep>[OvermarkStep(anchorId: 't', title: 'T')],
      );
      final Future<OvermarkAnnouncementOutcome> note =
          Overmark.showAnnouncement(
        context,
        announcement: _note('n', 'Note'),
      );
      await _pumpReady(tester);
      expect(find.text('Note'), findsNothing);

      await _tapNext(tester);
      expect(await tour, OvermarkOutcome.completed);
      await tester.pumpAndSettle();
      expect(find.text('Note'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(await note, isNot(OvermarkAnnouncementOutcome.notShown));
    });

    testWidgets('clearQueue drops waiting calls', (WidgetTester tester) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['c'])));
      final BuildContext context = _contextOf(tester);

      final Future<OvermarkOutcome> first = Overmark.show(
        context,
        config: _fastReady,
        steps: const <OvermarkStep>[OvermarkStep(anchorId: 'c', title: 'Now')],
      );
      final Future<OvermarkOutcome> waiting = Overmark.show(
        context,
        config: _fastReady,
        whenBusy: OvermarkWhenBusy.queue,
        steps: const <OvermarkStep>[
          OvermarkStep(anchorId: 'c', title: 'Never'),
        ],
      );
      await _pumpReady(tester);
      Overmark.clearQueue();
      expect(await waiting, OvermarkOutcome.notShown);

      await _tapNext(tester);
      expect(await first, OvermarkOutcome.completed);
      await tester.pumpAndSettle();
      expect(find.text('Never'), findsNothing);
      expect(Overmark.isBusy, isFalse);
    });

    testWidgets('a queued showOnce is not queued twice for the same id', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(body: _anchors(<String>['o'])));
      final BuildContext context = _contextOf(tester);
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();

      Future<OvermarkOutcome> once() => Overmark.showOnce(
            context,
            tourId: 'welcome',
            storage: storage,
            markPolicy: OvermarkMarkPolicy.onComplete,
            config: _fastReady,
            whenBusy: OvermarkWhenBusy.queue,
            steps: const <OvermarkStep>[
              OvermarkStep(anchorId: 'o', title: 'Welcome'),
            ],
          );

      final Future<OvermarkOutcome> blocker = Overmark.show(
        context,
        config: _fastReady,
        steps: const <OvermarkStep>[OvermarkStep(anchorId: 'o', title: 'X')],
      );
      final Future<OvermarkOutcome> a = once();
      final Future<OvermarkOutcome> b = once();
      await _pumpReady(tester);
      expect(await b, OvermarkOutcome.notShown);

      await _tapNext(tester);
      await blocker;
      await _pumpReady(tester);
      expect(find.text('Welcome'), findsOneWidget);
      await _tapNext(tester);
      expect(await a, OvermarkOutcome.completed);
      expect(Overmark.queueLength, 0);
    });
  });

  testWidgets('warns in debug about tours longer than five steps', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(body: _anchors(<String>['l'])));
    final List<String> printed = <String>[];
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) printed.add(message);
    };
    // Restored inside the test: the binding checks debugPrint is back before
    // tear-down callbacks run.
    try {
      final OvermarkController controller = OvermarkController();
      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        config: _fastReady,
        controller: controller,
        steps: <OvermarkStep>[
          for (int i = 0; i < 6; i++)
            OvermarkStep(anchorId: 'l', title: 'Step $i'),
        ],
      );
      await _pumpReady(tester);
      controller.skip();
      await tester.pumpAndSettle();
      await tour;
    } finally {
      debugPrint = original;
    }
    expect(printed.where((String m) => m.contains('6 steps')), hasLength(1));
  });
}
