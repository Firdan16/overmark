// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmark/overmark.dart';
import 'package:overmark/src/widgets/spotlight_painter.dart';

const OvermarkConfig _fastReady = OvermarkConfig(
  readinessTimeout: Duration(milliseconds: 80),
  readinessInterval: Duration(milliseconds: 20),
);

Widget _app(List<GlobalKey> anchors, {ThemeData? theme, Widget? extra}) {
  return MaterialApp(
    theme: theme,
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

Future<void> _pumpReady(
  WidgetTester tester, {
  Duration elapsed = const Duration(milliseconds: 100),
}) async {
  await tester.pump();
  await tester.pump(elapsed);
  await tester.pumpAndSettle();
}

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
    await _pumpReady(tester);

    expect(find.text('First'), findsOneWidget);
    expect(find.text('Step one'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Back'), findsNothing);

    await tester.tap(find.text('Next'));
    await _pumpReady(tester);

    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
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
    await _pumpReady(tester);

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
    await _pumpReady(tester);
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
    await _pumpReady(tester);

    await tester.tapAt(const Offset(8, 8));
    await _pumpReady(tester);
    expect(find.text('Second'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('steps without a mounted anchor are skipped after timeout', (
    WidgetTester tester,
  ) async {
    final GlobalKey mounted = GlobalKey();
    final GlobalKey orphan = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[mounted]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: _fastReady,
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: orphan, title: 'Gone'),
        OvermarkStep(anchorKey: mounted, title: 'Here'),
      ],
    );
    await _pumpReady(tester);

    expect(find.text('Gone'), findsNothing);
    expect(find.text('Here'), findsOneWidget);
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

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: _fastReady,
      steps: <OvermarkStep>[OvermarkStep(anchorKey: orphan, title: 'Gone')],
    );
    await _pumpReady(tester);

    expect(await tour, OvermarkOutcome.notShown);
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
    await _pumpReady(tester);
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
        previous: 'Kembali',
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
    await _pumpReady(tester);

    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await _pumpReady(tester);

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
    await _pumpReady(tester);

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
    await _pumpReady(tester);

    expect(controller.isShowing, isTrue);
    expect(controller.stepCount, 2);

    controller.next();
    await _pumpReady(tester);
    expect(controller.currentStep, 1);
    expect(find.text('Second'), findsOneWidget);

    controller.previous();
    await _pumpReady(tester);
    expect(find.text('First'), findsOneWidget);

    controller.finish();
    await tester.pumpAndSettle();

    expect(await tour, OvermarkOutcome.completed);
    expect(controller.isShowing, isFalse);
    expect(seen, <int>[0, 1, 0]);
  });

  testWidgets('action gate requires completeAction', (
    WidgetTester tester,
  ) async {
    final GlobalKey target = GlobalKey();
    final OvermarkController controller = OvermarkController();
    var pressed = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: FilledButton(
              key: target,
              onPressed: () {
                pressed += 1;
                controller.completeAction();
              },
              child: const Text('Start'),
            ),
          ),
        ),
      ),
    );

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      controller: controller,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: target,
          title: 'Tap Start',
          message: 'Press the button to continue.',
          gate: OvermarkStepGate.action,
        ),
      ],
    );
    await _pumpReady(tester);

    expect(find.text('Tap Start'), findsOneWidget);
    expect(find.text('Got it'), findsNothing);
    expect(controller.isAwaitingAction, isTrue);

    // Barrier tap must not advance.
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('Tap Start'), findsOneWidget);

    // next() is a no-op while awaiting action.
    controller.next();
    await tester.pumpAndSettle();
    expect(find.text('Tap Start'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(pressed, 1);
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('action hole blocks taps before arm and when gate is none', (
    WidgetTester tester,
  ) async {
    final GlobalKey target = GlobalKey();
    var pressed = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: FilledButton(
              key: target,
              onPressed: () => pressed += 1,
              child: const Text('Target'),
            ),
          ),
        ),
      ),
    );

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: const OvermarkConfig(advanceOnBarrierTap: false),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: target, title: 'Info'),
      ],
    );
    await _pumpReady(tester);

    await tester.tap(find.text('Target'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(pressed, 0);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('markPolicy onComplete does not mark when skipped', (
    WidgetTester tester,
  ) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));
    final storage = InMemoryOvermarkStorage();

    final Future<OvermarkOutcome> tour = Overmark.showOnce(
      _contextOf(tester),
      tourId: 'skip-me',
      storage: storage,
      markPolicy: OvermarkMarkPolicy.onComplete,
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First'),
        OvermarkStep(anchorKey: second, title: 'Second'),
      ],
    );
    await _pumpReady(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.skipped);
    expect(await storage.hasShown('skip-me'), isFalse);

    final Future<OvermarkOutcome> again = Overmark.showOnce(
      _contextOf(tester),
      tourId: 'skip-me',
      storage: storage,
      markPolicy: OvermarkMarkPolicy.onComplete,
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First'),
      ],
    );
    await _pumpReady(tester);
    expect(find.text('First'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await again, OvermarkOutcome.completed);
    expect(await storage.hasShown('skip-me'), isTrue);
  });

  testWidgets('markPolicy onAction marks after completeAction', (
    WidgetTester tester,
  ) async {
    final GlobalKey target = GlobalKey();
    final controller = OvermarkController();
    final storage = InMemoryOvermarkStorage();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: FilledButton(
              key: target,
              onPressed: controller.completeAction,
              child: const Text('Do it'),
            ),
          ),
        ),
      ),
    );

    final Future<OvermarkOutcome> tour = Overmark.showOnce(
      _contextOf(tester),
      tourId: 'action-tour',
      storage: storage,
      markPolicy: OvermarkMarkPolicy.onAction,
      controller: controller,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: target,
          title: 'Act',
          gate: OvermarkStepGate.action,
        ),
      ],
    );
    await _pumpReady(tester);
    expect(await storage.hasShown('action-tour'), isFalse);

    await tester.tap(find.text('Do it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
    expect(await storage.hasShown('action-tour'), isTrue);
  });

  testWidgets('prepare throw skips the step without crashing', (
    WidgetTester tester,
  ) async {
    final GlobalKey good = GlobalKey();
    final GlobalKey bad = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[bad, good]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: _fastReady,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: bad,
          title: 'Bad',
          prepare: (_) async => throw StateError('boom'),
        ),
        OvermarkStep(anchorKey: good, title: 'Good'),
      ],
    );
    await _pumpReady(tester);

    expect(find.text('Bad'), findsNothing);
    expect(find.text('Good'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('showPrevious false hides Back', (WidgetTester tester) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: const OvermarkConfig(showPrevious: false),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'First'),
        OvermarkStep(anchorKey: second, title: 'Second'),
      ],
    );
    await _pumpReady(tester);
    await tester.tap(find.text('Next'));
    await _pumpReady(tester);

    expect(find.text('Back'), findsNothing);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('delayed anchor becomes ready via prepare', (
    WidgetTester tester,
  ) async {
    final GlobalKey lateKey = GlobalKey();
    var showLate = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return Column(
                children: <Widget>[
                  if (showLate) SizedBox(key: lateKey, width: 100, height: 40),
                  TextButton(
                    onPressed: () async {
                      await Overmark.show(
                        context,
                        config: _fastReady,
                        steps: <OvermarkStep>[
                          OvermarkStep(
                            anchorKey: lateKey,
                            title: 'Late',
                            prepare: (_) async {
                              showLate = true;
                              (context as Element).markNeedsBuild();
                              await Future<void>.delayed(
                                const Duration(milliseconds: 30),
                              );
                            },
                          ),
                        ],
                      );
                    },
                    child: const Text('Go'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Late'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
  });

  testWidgets('concurrent show returns notShown', (WidgetTester tester) async {
    final GlobalKey anchor = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[anchor]));

    final Future<OvermarkOutcome> first = Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'One')],
    );
    await _pumpReady(tester);

    final OvermarkOutcome second = await Overmark.show(
      _contextOf(tester),
      steps: <OvermarkStep>[OvermarkStep(anchorKey: anchor, title: 'Two')],
    );
    expect(second, OvermarkOutcome.notShown);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await first, OvermarkOutcome.completed);
  });

  testWidgets('whisper lets host taps through the scrim', (
    WidgetTester tester,
  ) async {
    final GlobalKey tip = GlobalKey();
    var hostTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: <Widget>[
              // Anchor at bottom — card docks near it; host stays top-start.
              const Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(height: 48),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(key: tip, width: 120, height: 48),
              ),
              Align(
                alignment: Alignment.topLeft,
                child: TextButton(
                  onPressed: () => hostTaps++,
                  child: const Text('Host'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: const OvermarkConfig(
        pointerMode: OvermarkPointerMode.whisper,
        advanceOnBarrierTap: false,
      ),
      theme: const OvermarkTheme(showLeaderLine: false),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: tip, title: 'Whisper', message: 'Soft tip'),
      ],
    );
    await _pumpReady(tester);
    expect(find.text('Whisper'), findsOneWidget);

    await tester.tap(find.text('Host'));
    await tester.pump();
    expect(hostTaps, 1);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('secondary focus missing does not block the tour', (
    WidgetTester tester,
  ) async {
    final GlobalKey primary = GlobalKey();
    final GlobalKey missing = GlobalKey();

    await tester.pumpWidget(_app(<GlobalKey>[primary]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: _fastReady,
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: primary,
          title: 'Layers',
          secondaryFocus: <OvermarkFocus>[
            OvermarkFocus(anchorKey: missing),
          ],
        ),
      ],
    );
    await _pumpReady(tester);
    expect(find.text('Layers'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('action gate with secondary still completes via controller', (
    WidgetTester tester,
  ) async {
    final GlobalKey primary = GlobalKey();
    final GlobalKey secondary = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              SizedBox(key: primary, width: 140, height: 48),
              SizedBox(key: secondary, width: 140, height: 48),
            ],
          ),
        ),
      ),
    );

    final controller = OvermarkController();
    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      controller: controller,
      config: const OvermarkConfig(advanceOnBarrierTap: false),
      theme: const OvermarkTheme(secondaryHoleStrength: 0.5),
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: primary,
          title: 'Act',
          gate: OvermarkStepGate.action,
          secondaryFocus: <OvermarkFocus>[
            OvermarkFocus(anchorKey: secondary),
          ],
        ),
      ],
    );
    await _pumpReady(tester);
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Act'), findsOneWidget);
    expect(find.text('Next'), findsNothing);

    controller.completeAction();
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('disableAnimations snaps hole and skips pulse', (
    WidgetTester tester,
  ) async {
    final GlobalKey a = GlobalKey();
    final GlobalKey b = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          );
        },
        home: Scaffold(
          body: Column(
            children: <Widget>[
              SizedBox(key: a, width: 120, height: 48),
              SizedBox(key: b, width: 120, height: 48),
            ],
          ),
        ),
      ),
    );

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      theme: const OvermarkTheme(
        spotlightPulse: true,
        cardMotion: OvermarkCardMotion.fadeSlide,
      ),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: a, title: 'A'),
        OvermarkStep(anchorKey: b, title: 'B'),
      ],
    );
    await _pumpReady(tester);
    expect(find.text('A'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await _pumpReady(tester);
    expect(find.text('B'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  testWidgets('haptics enabled does not throw on next', (
    WidgetTester tester,
  ) async {
    final GlobalKey first = GlobalKey();
    final GlobalKey second = GlobalKey();
    await tester.pumpWidget(_app(<GlobalKey>[first, second]));

    final Future<OvermarkOutcome> tour = Overmark.show(
      _contextOf(tester),
      config: const OvermarkConfig(haptics: OvermarkHaptics.light),
      steps: <OvermarkStep>[
        OvermarkStep(anchorKey: first, title: 'One'),
        OvermarkStep(anchorKey: second, title: 'Two'),
      ],
    );
    await _pumpReady(tester);
    await tester.tap(find.text('Next'));
    await _pumpReady(tester);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(await tour, OvermarkOutcome.completed);
  });

  test('spotlight painter shouldRepaint when rim changes', () {
    const a = SpotlightPainter(
      hole: Rect.fromLTWH(0, 0, 40, 40),
      shape: OvermarkShape.rrect,
      radius: 8,
      scrimColor: Color(0x99000000),
      borderColor: Color(0xFFFFFFFF),
      borderWidth: 2,
    );
    const b = SpotlightPainter(
      hole: Rect.fromLTWH(0, 0, 40, 40),
      shape: OvermarkShape.rrect,
      radius: 8,
      scrimColor: Color(0x99000000),
      borderColor: Color(0xFFFFFFFF),
      borderWidth: 2,
      rimBlur: 8,
    );
    expect(a.shouldRepaint(b), isTrue);
  });
}
