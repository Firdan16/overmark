import 'dart:async';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';
import 'package:overmark/src/overmark_version.dart';

const OvermarkConfig _fastReady = OvermarkConfig(
  readinessTimeout: Duration(milliseconds: 300),
  readinessInterval: Duration(milliseconds: 20),
);

Widget _app(
  Widget body, {
  OvermarkStorage? storage,
  OvermarkTheme? theme,
  bool animations = false,
}) {
  return OvermarkScope(
    storage: storage,
    config: _fastReady,
    theme: theme,
    child: MaterialApp(
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: !animations),
        child: child!,
      ),
      home: Scaffold(body: Center(child: body)),
    ),
  );
}

BuildContext _home(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).first);

/// Pumps real time in small steps, so readiness polls and page transitions
/// run, then lets the last frames settle.
Future<void> _run(WidgetTester tester, [int milliseconds = 1200]) async {
  for (int t = 0; t < milliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

Widget _box(String label, {GlobalKey? key, double width = 160}) {
  return SizedBox(
    key: key,
    width: width,
    height: 48,
    child: Center(child: Text(label)),
  );
}

OvermarkAnnouncementItem _item(String id, [String? title]) {
  return OvermarkAnnouncementItem(
    id: id,
    title: title ?? 'Item $id',
    description: 'About $id.',
  );
}

class _DetailPage extends StatelessWidget {
  const _DetailPage({this.withAnchor = true});

  final bool withAnchor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail')),
      body: Center(
        child: withAnchor
            ? OvermarkAnchor(id: 'export', child: _box('Export'))
            : _box('Nothing to see'),
      ),
    );
  }
}

OvermarkStepPrepare _push({
  bool withAnchor = true,
  bool replace = false,
}) {
  return (BuildContext context) async {
    final Route<void> route = MaterialPageRoute<void>(
      builder: (_) => _DetailPage(withAnchor: withAnchor),
    );
    final NavigatorState navigator = Navigator.of(context);
    unawaited(
        replace ? navigator.pushReplacement(route) : navigator.push(route));
  };
}

void main() {
  group('versions', () {
    test('compare like semver, ignoring build metadata', () {
      expect(compareOvermarkVersions('1.4', '1.4.0'), 0);
      expect(compareOvermarkVersions('1.4.0+12', '1.4.0'), 0);
      expect(compareOvermarkVersions('v1.4.0', '1.4.0'), 0);
      expect(compareOvermarkVersions('1.10.0', '1.9.3'), greaterThan(0));
      expect(compareOvermarkVersions('1.9.3', '1.10.0'), lessThan(0));
      expect(compareOvermarkVersions('2.0.0-beta', '2.0.0'), lessThan(0));
      expect(compareOvermarkVersions('2.0.0', '2.0.0-rc.1'), greaterThan(0));
      expect(
        compareOvermarkVersions('2.0.0-beta.2', '2.0.0-beta.10'),
        lessThan(0),
      );
      expect(
        compareOvermarkVersions('2.0.0-alpha', '2.0.0-beta'),
        lessThan(0),
      );
      expect(
        compareOvermarkVersions('2.0.0-beta', '2.0.0-beta.1'),
        lessThan(0),
      );
    });

    test('normalize to three numbers without build metadata', () {
      expect(normalizeOvermarkVersion(' 1.4+7 '), '1.4.0');
      expect(normalizeOvermarkVersion('1.04.0'), '1.4.0');
      expect(normalizeOvermarkVersion('2.0.0-beta.1+3'), '2.0.0-beta.1');
    });
  });

  group('conditional steps', () {
    testWidgets('visibleIf leaves steps out and progress counts the rest', (
      WidgetTester tester,
    ) async {
      final GlobalKey a = GlobalKey();
      final GlobalKey b = GlobalKey();
      final GlobalKey c = GlobalKey();
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _box('A', key: a),
              _box('B', key: b),
              _box('C', key: c)
            ],
          ),
        ),
      );
      final List<OvermarkEvent> events = <OvermarkEvent>[];
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        onEvent: events.add,
        steps: <OvermarkStep>[
          OvermarkStep(anchorKey: a, id: 'a', title: 'Step A'),
          OvermarkStep(
            anchorKey: b,
            id: 'b',
            title: 'Step B',
            visibleIf: (_) => false,
          ),
          OvermarkStep(
            anchorKey: c,
            id: 'c',
            title: 'Step C',
            // Conditions may be async.
            visibleIf: (_) async => true,
          ),
        ],
      );
      await _run(tester, 300);

      expect(find.text('Step A'), findsOneWidget);
      expect(events.first.stepCount, 2);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(find.text('Step C'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);

      expect(await tour, OvermarkOutcome.completed);
      expect(
        events
            .where((OvermarkEvent e) => e.type == OvermarkEventType.stepShown)
            .map((OvermarkEvent e) => e.stepId),
        <String>['a', 'c'],
      );
    });

    testWidgets('a throwing condition hides only its step', (
      WidgetTester tester,
    ) async {
      final GlobalKey a = GlobalKey();
      final GlobalKey b = GlobalKey();
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[_box('A', key: a), _box('B', key: b)],
          ),
        ),
      );
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorKey: a,
            title: 'Step A',
            visibleIf: (_) => throw StateError('broken'),
          ),
          OvermarkStep(anchorKey: b, title: 'Step B'),
        ],
      );
      await _run(tester, 300);

      expect(tester.takeException(), isStateError);
      expect(find.text('Step A'), findsNothing);
      expect(find.text('Step B'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('skipIfUsed follows markUsed in the scope storage', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      final GlobalKey a = GlobalKey();
      final GlobalKey b = GlobalKey();
      await tester.pumpWidget(
        _app(
          storage: storage,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[_box('A', key: a), _box('B', key: b)],
          ),
        ),
      );
      final BuildContext context = _home(tester);
      expect(await Overmark.hasUsed(context, 'export'), isFalse);
      await Overmark.markUsed(context, 'export');
      expect(await Overmark.hasUsed(context, 'export'), isTrue);
      expect(await storage.hasShown('used:export'), isTrue);

      final Future<OvermarkOutcome> tour = Overmark.show(
        context,
        steps: <OvermarkStep>[
          OvermarkStep(anchorKey: a, title: 'Export', skipIfUsed: 'export'),
          OvermarkStep(anchorKey: b, title: 'Search', skipIfUsed: 'search'),
        ],
      );
      await _run(tester, 300);
      expect(find.text('Export'), findsNothing);
      expect(find.text('Search'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);

      await Overmark.forgetUsed(context, 'export');
      expect(await Overmark.hasUsed(context, 'export'), isFalse);
    });

    testWidgets('an anchor with marksUsed records a tap, not a drag', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await tester.pumpWidget(
        _app(
          storage: storage,
          OvermarkAnchor(
            id: 'filters',
            marksUsed: true,
            child: GestureDetector(onTap: () {}, child: _box('Filters')),
          ),
        ),
      );
      await tester.drag(find.text('Filters'), const Offset(0, 60));
      await tester.pumpAndSettle();
      expect(await storage.hasShown('used:filters'), isFalse);

      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      expect(await storage.hasShown('used:filters'), isTrue);
    });

    testWidgets('a tour with every step hidden is not shown nor marked', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      final GlobalKey a = GlobalKey();
      await tester.pumpWidget(_app(storage: storage, _box('A', key: a)));
      await storage.markShown('used:a');

      final OvermarkOutcome outcome = await Overmark.showOnce(
        _home(tester),
        tourId: 'all_hidden',
        steps: <OvermarkStep>[
          OvermarkStep(anchorKey: a, title: 'A', skipIfUsed: 'a'),
        ],
      );
      expect(outcome, OvermarkOutcome.notShown);
      expect(await storage.hasShown('all_hidden'), isFalse);
      expect(Overmark.isBusy, isFalse);
    });
  });

  group('input steps', () {
    late TextEditingController text;
    late FocusNode focus;
    late GlobalKey other;

    setUp(() {
      text = TextEditingController();
      focus = FocusNode();
      other = GlobalKey();
    });

    tearDown(() {
      text.dispose();
      focus.dispose();
    });

    Widget page() {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          OvermarkAnchor(
            id: 'search',
            child: SizedBox(
              width: 260,
              child: TextField(controller: text, focusNode: focus),
            ),
          ),
          const SizedBox(height: 200),
          _box('Other', key: other),
        ],
      );
    }

    List<OvermarkStep> steps({bool Function(String)? complete}) {
      return <OvermarkStep>[
        OvermarkStep(
          anchorId: 'search',
          id: 'search',
          title: 'Search',
          gate: OvermarkStepGate.input,
          inputController: text,
          inputComplete: complete,
        ),
        OvermarkStep(anchorKey: other, id: 'other', title: 'Other step'),
      ];
    }

    testWidgets('Next appears once the user types, then the keyboard closes', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(page()));
      final List<OvermarkEvent> events = <OvermarkEvent>[];
      var actions = 0;
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: steps(),
        onEvent: events.add,
        onActionCompleted: () => actions++,
      );
      await _run(tester, 300);
      expect(find.byKey(OvermarkKeys.next), findsNothing);

      // The hole passes the tap through, so the real field takes focus.
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focus.hasFocus, isTrue);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(find.byKey(OvermarkKeys.next), findsNothing);

      await tester.enterText(find.byType(TextField), 'tea');
      await tester.pump();
      expect(find.byKey(OvermarkKeys.next), findsOneWidget);
      expect(actions, 1);
      expect(
        events.map((OvermarkEvent e) => e.type),
        contains(OvermarkEventType.actionCompleted),
      );

      // Still typing: a tap beside the field does not skip ahead, and the
      // field stays reachable.
      await tester.tapAt(const Offset(4, 4));
      await tester.pump();
      expect(find.text('Search'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'tea time');
      await tester.pump();
      expect(text.text, 'tea time');

      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(find.text('Other step'), findsOneWidget);
      expect(focus.hasFocus, isFalse);

      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('inputComplete decides what counts as done', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(page()));
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: steps(complete: (String value) => value.length >= 3),
      );
      await _run(tester, 300);
      await tester.enterText(find.byType(TextField), 'ab');
      await tester.pump();
      expect(find.byKey(OvermarkKeys.next), findsNothing);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(find.byKey(OvermarkKeys.next), findsOneWidget);

      await tester.tap(find.byKey(OvermarkKeys.skip));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.skipped);
    });

    testWidgets('a field that already holds text is done straight away', (
      WidgetTester tester,
    ) async {
      text.text = 'already here';
      await tester.pumpWidget(_app(page()));
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: steps(),
      );
      await _run(tester, 300);
      expect(find.byKey(OvermarkKeys.next), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.skip));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.skipped);
    });

    testWidgets('tapping the anchor does not complete it; the host can', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(page()));
      final OvermarkController controller = OvermarkController();
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: steps(),
        controller: controller,
      );
      await _run(tester, 300);
      await tester.tap(find.byType(TextField));
      await _run(tester, 300);
      expect(find.text('Search'), findsOneWidget);
      expect(controller.isAwaitingAction, isTrue);

      controller.completeAction();
      await _run(tester, 300);
      expect(find.text('Other step'), findsOneWidget);
      expect(focus.hasFocus, isFalse);
      controller.skip();
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.skipped);
    });

    testWidgets('showOnce with the onAction policy marks when typed', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await tester.pumpWidget(_app(storage: storage, page()));
      final Future<OvermarkOutcome> tour = Overmark.showOnce(
        _home(tester),
        tourId: 'typing',
        markPolicy: OvermarkMarkPolicy.onAction,
        steps: steps(),
      );
      await _run(tester, 300);
      expect(await storage.hasShown('typing'), isFalse);
      await tester.enterText(find.byType(TextField), 'x');
      await tester.pump();
      expect(await storage.hasShown('typing'), isTrue);
      await tester.tap(find.byKey(OvermarkKeys.skip));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.skipped);
    });

    test('an input step needs its controller', () {
      expect(
        () => OvermarkStep(
          anchorId: 'search',
          title: 'Search',
          gate: OvermarkStepGate.input,
        ),
        throwsAssertionError,
      );
    });
  });

  group('steps on another page', () {
    testWidgets('a step opens its page and the tour continues there', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          OvermarkAnchor(id: 'home', child: _box('Home')),
          // Real page transitions, so the hole must wait for the slide.
          animations: true,
        ),
      );
      Rect? hole;
      final List<OvermarkEvent> events = <OvermarkEvent>[];
      final OvermarkController controller = OvermarkController();
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        controller: controller,
        onEvent: events.add,
        steps: <OvermarkStep>[
          const OvermarkStep(anchorId: 'home', id: 'home', title: 'Home step'),
          OvermarkStep(
            anchorId: 'export',
            id: 'export',
            title: 'Export your week',
            navigate: _push(),
            cardBuilder: (BuildContext context, OvermarkStepDetails details) {
              hole = details.anchorRect;
              return OvermarkCard(
                details: details,
                theme: const OvermarkTheme().resolve(context),
                labels: const OvermarkLabels(),
                config: const OvermarkConfig(),
              );
            },
          ),
        ],
      );
      await _run(tester, 300);
      expect(find.text('Home step'), findsOneWidget);

      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester);
      expect(find.text('Detail'), findsOneWidget);
      expect(find.text('Export your week'), findsOneWidget);
      // Earlier steps are on the page underneath: no way back.
      expect(find.byKey(OvermarkKeys.previous), findsNothing);
      controller.previous();
      await _run(tester, 300);
      expect(find.text('Export your week'), findsOneWidget);
      expect(Overmark.isShowing, isTrue);

      // The hole opened on the anchor where the page came to rest.
      final Rect anchor = tester.getRect(find.text('Export').first);
      expect(hole, isNotNull);
      expect(hole!.center.dx, closeTo(anchor.center.dx, 1));
      expect(hole!.center.dy, closeTo(anchor.center.dy, 1));

      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
      expect(
        events.map((OvermarkEvent e) => '${e.type.name}:${e.stepId}'),
        <String>[
          'tourStarted:home',
          'stepShown:home',
          'stepShown:export',
          'tourEnded:export',
        ],
      );
      expect(Overmark.isBusy, isFalse);
    });

    testWidgets('the first step may navigate before the tour appears', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(_box('Home')));
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: <OvermarkStep>[
          OvermarkStep(
            anchorId: 'export',
            title: 'Export your week',
            navigate: _push(),
          ),
        ],
      );
      await _run(tester);
      expect(find.text('Detail'), findsOneWidget);
      expect(find.text('Export your week'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('it keeps going when the starting page is replaced', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(OvermarkAnchor(id: 'home', child: _box('Home'))),
      );
      var finished = 0;
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        onFinish: () => finished++,
        steps: <OvermarkStep>[
          const OvermarkStep(anchorId: 'home', title: 'Home step'),
          OvermarkStep(
            anchorId: 'export',
            title: 'Export your week',
            navigate: _push(replace: true),
          ),
        ],
      );
      await _run(tester, 300);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester);
      expect(find.text('Home'), findsNothing);
      expect(find.text('Export your week'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
      expect(finished, 1);
    });

    testWidgets('no anchor on the new page ends the tour as completed', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(OvermarkAnchor(id: 'home', child: _box('Home'))),
      );
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: <OvermarkStep>[
          const OvermarkStep(anchorId: 'home', title: 'Home step'),
          OvermarkStep(
            anchorId: 'export',
            title: 'Export your week',
            navigate: _push(withAnchor: false),
          ),
        ],
      );
      await _run(tester, 300);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester);
      expect(await tour, OvermarkOutcome.completed);
      expect(find.text('Nothing to see'), findsOneWidget);
      expect(Overmark.isShowing, isFalse);
      expect(Overmark.isBusy, isFalse);
    });

    testWidgets('a navigate that throws skips its step', (
      WidgetTester tester,
    ) async {
      final GlobalKey later = GlobalKey();
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              OvermarkAnchor(id: 'home', child: _box('Home')),
              _box('Later', key: later),
            ],
          ),
        ),
      );
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: <OvermarkStep>[
          const OvermarkStep(anchorId: 'home', title: 'Home step'),
          OvermarkStep(
            anchorId: 'export',
            title: 'Export your week',
            navigate: (_) async => throw StateError('no route'),
          ),
          OvermarkStep(anchorKey: later, title: 'Later step'),
        ],
      );
      await _run(tester, 300);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester);
      expect(find.text('Later step'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('skipping on the new page ends the tour there', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(OvermarkAnchor(id: 'home', child: _box('Home'))),
      );
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: <OvermarkStep>[
          const OvermarkStep(anchorId: 'home', title: 'Home step'),
          OvermarkStep(
            anchorId: 'export',
            title: 'Export your week',
            navigate: _push(),
          ),
          const OvermarkStep(anchorId: 'home', title: 'Back home'),
        ],
      );
      await _run(tester, 300);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester);
      await tester.tap(find.byKey(OvermarkKeys.skip));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.skipped);
      expect(find.text('Detail'), findsOneWidget);
    });
  });

  group('tap hint', () {
    Future<Future<OvermarkOutcome>> start(
      WidgetTester tester, {
      required bool hint,
      bool animations = false,
      OvermarkController? controller,
    }) async {
      final GlobalKey next = GlobalKey();
      await tester.pumpWidget(
        _app(
          theme: OvermarkTheme(tapHint: hint),
          animations: animations,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              OvermarkAnchor(
                id: 'start',
                child: ElevatedButton(
                  onPressed: () {},
                  child: const Text('Start'),
                ),
              ),
              const SizedBox(height: 120),
              _box('Next thing', key: next),
            ],
          ),
        ),
      );
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        controller: controller,
        steps: <OvermarkStep>[
          const OvermarkStep(
            anchorId: 'start',
            title: 'Press Start',
            gate: OvermarkStepGate.action,
          ),
          OvermarkStep(anchorKey: next, title: 'After'),
        ],
      );
      return tour;
    }

    testWidgets('a hand taps the hole until the action is done', (
      WidgetTester tester,
    ) async {
      final Future<OvermarkOutcome> tour = await start(tester, hint: true);
      await _run(tester, 300);
      expect(find.byKey(OvermarkKeys.tapHint), findsOneWidget);
      final Rect hand = tester.getRect(find.byKey(OvermarkKeys.tapHint));
      expect(hand, isNot(Rect.zero));

      // The hand ignores pointers: the real button still gets the tap.
      await tester.tap(find.text('Start'));
      await _run(tester, 300);
      expect(find.text('After'), findsOneWidget);
      expect(find.byKey(OvermarkKeys.tapHint), findsNothing);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
    });

    testWidgets('it is off by default', (WidgetTester tester) async {
      final Future<OvermarkOutcome> tour = await start(tester, hint: false);
      await _run(tester, 300);
      expect(find.text('Press Start'), findsOneWidget);
      expect(find.byKey(OvermarkKeys.tapHint), findsNothing);
      await tester.tap(find.byKey(OvermarkKeys.skip));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.skipped);
    });

    testWidgets('it loops with animations on and stops with the tour', (
      WidgetTester tester,
    ) async {
      final OvermarkController controller = OvermarkController();
      final Future<OvermarkOutcome> tour = await start(
        tester,
        hint: true,
        animations: true,
        controller: controller,
      );
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(OvermarkKeys.tapHint), findsOneWidget);
      controller.skip();
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(await tour, OvermarkOutcome.skipped);
      expect(find.byKey(OvermarkKeys.tapHint), findsNothing);
    });
  });

  group("What's New", () {
    final GlobalKey pin = GlobalKey();

    List<OvermarkRelease> releases({bool tour = false}) {
      return <OvermarkRelease>[
        OvermarkRelease(version: '1.2.0', items: <OvermarkAnnouncementItem>[
          _item('old', 'Old thing'),
        ]),
        OvermarkRelease(version: '1.3.0', items: <OvermarkAnnouncementItem>[
          _item('focus', 'Focus mode'),
        ]),
        OvermarkRelease(
          version: '1.4.0',
          title: 'Sessions got smarter',
          message: 'Two small changes.',
          items: <OvermarkAnnouncementItem>[_item('pin', 'Pin a session')],
          tour: tour
              ? <OvermarkStep>[OvermarkStep(anchorKey: pin, title: 'Pin it')]
              : const <OvermarkStep>[],
        ),
        OvermarkRelease(version: '1.5.0', items: <OvermarkAnnouncementItem>[
          _item('future', 'Not yet'),
        ]),
      ];
    }

    Future<void> pumpHome(WidgetTester tester, OvermarkStorage storage) {
      return tester.pumpWidget(
        _app(storage: storage, _box('Pin', key: pin)),
      );
    }

    testWidgets('a fresh install hears nothing and remembers that', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await pumpHome(tester, storage);
      final OvermarkWhatsNewResult result = await Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.4.0',
        releases: releases(),
      );
      expect(result.wasShown, isFalse);
      expect(await storage.hasShown('whatsnew:started'), isTrue);
      expect(await storage.hasShown('whatsnew:1.3.0'), isTrue);
      expect(await storage.hasShown('whatsnew:1.4.0'), isTrue);
      expect(await storage.hasShown('whatsnew:1.5.0'), isFalse);
    });

    testWidgets('an update shows every unseen release, newest first', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('whatsnew:started');
      await storage.markShown('whatsnew:1.2.0');
      await pumpHome(tester, storage);

      final Future<OvermarkWhatsNewResult> call = Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.4.0+20',
        releases: releases(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Version 1.4.0'), findsWidgets);
      expect(find.text('Sessions got smarter'), findsOneWidget);
      expect(find.text('Two small changes.'), findsOneWidget);
      expect(find.text('Pin a session'), findsOneWidget);
      expect(find.text('Focus mode'), findsOneWidget);
      expect(find.text('Version 1.3.0'), findsOneWidget);
      expect(find.text('Old thing'), findsNothing);
      expect(find.text('Not yet'), findsNothing);
      // Newest release's items come first.
      expect(
        tester.getTopLeft(find.text('Pin a session')).dy,
        lessThan(tester.getTopLeft(find.text('Focus mode')).dy),
      );

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      final OvermarkWhatsNewResult result = await call;
      expect(result.announcement, OvermarkAnnouncementOutcome.completed);
      expect(result.tour, isNull);
      expect(result.versions, <String>['1.4.0', '1.3.0']);
      expect(await storage.hasShown('whatsnew:1.4.0'), isTrue);

      final OvermarkWhatsNewResult again = await Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.4.0',
        releases: releases(),
      );
      expect(again.wasShown, isFalse);

      // The next version brings only its own release.
      final Future<OvermarkWhatsNewResult> later = Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.5.0',
        releases: releases(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Not yet'), findsOneWidget);
      expect(find.text("What's new"), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect((await later).versions, <String>['1.5.0']);
    });

    testWidgets('showOnFirstRun shows the current release only', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await pumpHome(tester, storage);
      final Future<OvermarkWhatsNewResult> call = Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.4.0',
        releases: releases(),
        showOnFirstRun: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('Pin a session'), findsOneWidget);
      expect(find.text('Focus mode'), findsNothing);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect((await call).versions, <String>['1.4.0']);
      expect(await storage.hasShown('whatsnew:1.3.0'), isTrue);
    });

    testWidgets('its button starts the tour of the changes', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('whatsnew:started');
      await storage.markShown('whatsnew:1.2.0');
      await storage.markShown('whatsnew:1.3.0');
      await pumpHome(tester, storage);

      final Future<OvermarkWhatsNewResult> call = Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.4.0',
        releases: releases(tour: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('Got it'), findsNothing);
      // Screen readers hear the button once, not twice.
      expect(find.bySemanticsLabel('Show me'), findsOneWidget);
      await tester.tap(find.text('Show me'));
      await _run(tester, 400);
      expect(find.text('Pin it'), findsOneWidget);
      expect(Overmark.isShowing, isTrue);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);

      final OvermarkWhatsNewResult result = await call;
      expect(result.announcement, OvermarkAnnouncementOutcome.completed);
      expect(result.tour, OvermarkOutcome.completed);
      expect(Overmark.isBusy, isFalse);
      semantics.dispose();
    });

    testWidgets('dismissing the sheet skips the tour but still remembers', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('whatsnew:started');
      await pumpHome(tester, storage);

      final Future<OvermarkWhatsNewResult> call = Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.4.0',
        releases: releases(tour: true),
      );
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final OvermarkWhatsNewResult result = await call;
      expect(result.announcement, OvermarkAnnouncementOutcome.dismissed);
      expect(result.tour, isNull);
      expect(find.text('Pin it'), findsNothing);
      expect(await storage.hasShown('whatsnew:1.4.0'), isTrue);
    });

    testWidgets('a busy slot leaves it for later', (WidgetTester tester) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('whatsnew:started');
      await pumpHome(tester, storage);
      final Future<OvermarkOutcome> tour = Overmark.show(
        _home(tester),
        steps: <OvermarkStep>[OvermarkStep(anchorKey: pin, title: 'Busy')],
      );
      await _run(tester, 300);

      final OvermarkWhatsNewResult result = await Overmark.showWhatsNew(
        _home(tester),
        currentVersion: '1.4.0',
        releases: releases(),
      );
      expect(result.wasShown, isFalse);
      expect(await storage.hasShown('whatsnew:1.4.0'), isFalse);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await _run(tester, 300);
      expect(await tour, OvermarkOutcome.completed);
    });

    test('a release needs a version and items', () {
      expect(
        () => OvermarkRelease(version: ' ', items: <OvermarkAnnouncementItem>[
          _item('a'),
        ]),
        throwsArgumentError,
      );
      expect(
        () => OvermarkRelease(
          version: '1.0.0',
          items: const <OvermarkAnnouncementItem>[],
        ),
        throwsArgumentError,
      );
    });
  });

  group('small additions', () {
    test('labels and announcement config copy', () {
      const OvermarkLabels labels = OvermarkLabels();
      expect(labels.whatsNewVersion('2.1.0'), 'Version 2.1.0');
      final OvermarkLabels id = labels.copyWith(
        whatsNewTitle: 'Yang baru',
        whatsNewEyebrow: 'Versi {version}',
        whatsNewTour: 'Tunjukkan',
      );
      expect(id.whatsNewVersion('2.1.0'), 'Versi 2.1.0');
      expect(id.whatsNewTitle, 'Yang baru');
      expect(id.whatsNewTour, 'Tunjukkan');
      expect(id.next, labels.next);

      const OvermarkAnnouncementConfig config = OvermarkAnnouncementConfig(
        radius: 12,
      );
      final OvermarkAnnouncementConfig copy =
          config.copyWith(closeLabel: 'Show me');
      expect(copy.closeLabel, 'Show me');
      expect(copy.radius, 12);
      expect(copy.dismissible, config.dismissible);

      const OvermarkTheme theme = OvermarkTheme();
      expect(theme.tapHint, isFalse);
      final OvermarkTheme on = theme.copyWith(tapHint: true, tapHintSize: 40);
      expect(on.tapHint, isTrue);
      expect(on.tapHintSize, 40);
    });
  });
}
