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

/// Most tests turn animations off: a pulsing beacon never settles, so
/// `pumpAndSettle` would time out.
Widget _app(
  Widget body, {
  OvermarkStorage? storage,
  bool animations = false,
}) {
  return OvermarkScope(
    storage: storage,
    config: _fastReady,
    child: MaterialApp(
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: !animations),
        child: child!,
      ),
      home: Scaffold(body: Center(child: body)),
    ),
  );
}

BuildContext _contextOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold));

Finder _dot(String title) => find.bySemanticsLabel('New: $title');

Widget _feature({VoidCallback? onTap, String label = 'Feature'}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: 160,
      height: 60,
      color: const Color(0xFFEEEEEE),
      alignment: Alignment.center,
      child: Text(label),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

void main() {
  group('OvermarkBeacon', () {
    testWidgets('tapping the dot shows a whisper tip, then retires it', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      OvermarkOutcome? opened;
      await tester.pumpWidget(
        _app(
          storage: storage,
          OvermarkBeacon(
            id: 'export',
            title: 'Export',
            message: 'Share your week.',
            onOpened: (OvermarkOutcome outcome) => opened = outcome,
            child: _feature(),
          ),
        ),
      );
      await _settle(tester);
      expect(_dot('Export'), findsOneWidget);

      await tester.tap(_dot('Export'));
      await _settle(tester);
      expect(find.text('Share your week.'), findsOneWidget);
      expect(_dot('Export'), findsNothing, reason: 'hidden while open');

      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pumpAndSettle();
      expect(opened, OvermarkOutcome.completed);
      expect(_dot('Export'), findsNothing);
      expect(
        await storage.hasShown(OvermarkBeacon.storageKey('export')),
        isTrue,
      );
      semantics.dispose();
    });

    testWidgets('the tip is a whisper: the app stays usable', (
      WidgetTester tester,
    ) async {
      var outsideTaps = 0;
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              OvermarkBeacon(id: 'w', title: 'Whisper', child: _feature()),
              const SizedBox(height: 200),
              TextButton(
                onPressed: () => outsideTaps++,
                child: const Text('Elsewhere'),
              ),
            ],
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(_dot('Whisper'));
      await _settle(tester);
      expect(find.byKey(OvermarkKeys.card), findsOneWidget);

      await tester.tap(find.text('Elsewhere'));
      await tester.pump();
      expect(outsideTaps, 1);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pumpAndSettle();
    });

    testWidgets('the dot is its own screen reader stop', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          storage: InMemoryOvermarkStorage(),
          ListView(
            shrinkWrap: true,
            children: const <Widget>[
              // One list item: a heading and a beacon on a section.
              Column(
                children: <Widget>[
                  Text('Schedule'),
                  OvermarkBeacon(
                    id: 'export',
                    title: 'Export',
                    // A list or card with no tap handler of its own.
                    child: SizedBox(width: 160, height: 60),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await _settle(tester);

      // Not merged into the heading above it.
      expect(tester.getSemantics(_dot('Export')).label, 'New: Export');
      expect(tester.getSemantics(find.text('Schedule')).label, 'Schedule');
      semantics.dispose();
    });

    testWidgets('a seen beacon never shows its dot', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown(OvermarkBeacon.storageKey('old'));
      await tester.pumpWidget(
        _app(
          storage: storage,
          OvermarkBeacon(id: 'old', title: 'Old', child: _feature()),
        ),
      );
      await _settle(tester);
      expect(_dot('Old'), findsNothing);
      expect(find.text('Feature'), findsOneWidget);
    });

    testWidgets('using the feature retires the beacon', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      var featureTaps = 0;
      await tester.pumpWidget(
        _app(
          storage: storage,
          OvermarkBeacon(
            id: 'use',
            title: 'Use',
            child: _feature(onTap: () => featureTaps++),
          ),
        ),
      );
      await _settle(tester);

      // A drag across the feature is not using it.
      await tester.drag(find.text('Feature'), const Offset(0, 30));
      await tester.pump();
      expect(_dot('Use'), findsOneWidget);

      await tester.tap(find.text('Feature'));
      await tester.pump();
      expect(featureTaps, 1);
      expect(_dot('Use'), findsNothing);
      expect(await storage.hasShown(OvermarkBeacon.storageKey('use')), isTrue);
    });

    testWidgets('markSeenOnChildTap: false keeps the dot', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          OvermarkBeacon(
            id: 'keep',
            title: 'Keep',
            markSeenOnChildTap: false,
            child: _feature(),
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(find.text('Feature'));
      await tester.pump();
      expect(_dot('Keep'), findsOneWidget);
    });

    testWidgets('refreshAll brings back a forgotten beacon', (
      WidgetTester tester,
    ) async {
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown(OvermarkBeacon.storageKey('again'));
      await tester.pumpWidget(
        _app(
          storage: storage,
          OvermarkBeacon(id: 'again', title: 'Again', child: _feature()),
        ),
      );
      await _settle(tester);
      expect(_dot('Again'), findsNothing);

      await storage.forget(OvermarkBeacon.storageKey('again'));
      OvermarkBeacon.refreshAll();
      await _settle(tester);
      expect(_dot('Again'), findsOneWidget);
    });

    testWidgets('disabled beacons stay hidden', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          OvermarkBeacon(
            id: 'off',
            title: 'Off',
            enabled: false,
            child: _feature(),
          ),
        ),
      );
      await _settle(tester);
      expect(_dot('Off'), findsNothing);
    });

    testWidgets('while another tour shows, the dot stays for later', (
      WidgetTester tester,
    ) async {
      final GlobalKey other = GlobalKey();
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              OvermarkBeacon(id: 'later', title: 'Later', child: _feature()),
              SizedBox(key: other, width: 50, height: 50),
            ],
          ),
        ),
      );
      await _settle(tester);
      final Future<OvermarkOutcome> tour = Overmark.show(
        _contextOf(tester),
        config: _fastReady.copyWith(pointerMode: OvermarkPointerMode.whisper),
        steps: <OvermarkStep>[OvermarkStep(anchorKey: other, title: 'Busy')],
      );
      await _settle(tester);

      await tester.tap(_dot('Later'));
      await _settle(tester);
      expect(find.text('Busy'), findsOneWidget);
      expect(_dot('Later'), findsOneWidget);

      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pumpAndSettle();
      await tour;
    });

    testWidgets('pulses with animations on and keeps the child tappable', (
      WidgetTester tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          animations: true,
          OvermarkBeacon(
            id: 'pulse',
            title: 'Pulse',
            markSeenOnChildTap: false,
            child: _feature(onTap: () => taps++),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'pulsing');

      await tester.tapAt(tester.getCenter(find.text('Feature')));
      await tester.pump();
      expect(taps, 1);

      // Unmount so the repeating pulse does not outlive the test.
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('OvermarkChecklist', () {
    List<OvermarkChecklistItem> items(GlobalKey key) => <OvermarkChecklistItem>[
          OvermarkChecklistItem(
            id: 'tour',
            title: 'Take the tour',
            steps: <OvermarkStep>[
              OvermarkStep(anchorKey: key, title: 'Tour step'),
            ],
          ),
          const OvermarkChecklistItem(
            id: 'real',
            title: 'Do the real thing',
            description: 'Ticks itself.',
          ),
        ];

    Widget page(
      GlobalKey key, {
      String? id = 'onboarding',
      OvermarkChecklistController? controller,
      VoidCallback? onAllDone,
      bool hideWhenDone = false,
      List<OvermarkChecklistItem>? list,
    }) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(key: key, width: 80, height: 40),
          SizedBox(
            width: 360,
            child: OvermarkChecklist(
              id: controller == null ? id : null,
              controller: controller,
              title: 'Get started',
              items: list ?? items(key),
              onAllDone: onAllDone,
              hideWhenDone: hideWhenDone,
            ),
          ),
        ],
      );
    }

    testWidgets('finishing an item tour ticks it; skipping does not', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(_app(page(key)));
      await _settle(tester);
      expect(find.text('0 of 2 done'), findsOneWidget);

      await tester.tap(find.text('Take the tour'));
      await _settle(tester);
      expect(find.text('Tour step'), findsOneWidget);
      await tester.binding.handlePopRoute(); // dismiss
      await tester.pumpAndSettle();
      expect(find.text('0 of 2 done'), findsOneWidget);

      await tester.tap(find.text('Take the tour'));
      await _settle(tester);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pumpAndSettle();
      expect(find.text('1 of 2 done'), findsOneWidget);
    });

    testWidgets('the app ticks items through the controller', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      final OvermarkChecklistController controller =
          OvermarkChecklistController(id: 'onboarding', storage: storage);
      addTearDown(controller.dispose);
      var allDone = 0;
      await tester.pumpWidget(
        _app(
          page(key, controller: controller, onAllDone: () => allDone++),
        ),
      );
      await _settle(tester);

      await controller.complete('real');
      await tester.pump();
      expect(find.text('1 of 2 done'), findsOneWidget);
      expect(controller.isDone('real'), isTrue);
      expect(allDone, 0);

      await controller.complete('tour');
      await tester.pump();
      expect(find.text('2 of 2 done'), findsOneWidget);
      expect(controller.isComplete, isTrue);
      expect(allDone, 1);

      await controller.complete('tour');
      await tester.pump();
      expect(allDone, 1, reason: 'fires once');
      expect(
        await storage.hasShown('checklist:onboarding:real'),
        isTrue,
      );
    });

    testWidgets('progress comes back from storage without celebrating', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('checklist:onboarding:tour');
      await storage.markShown('checklist:onboarding:real');
      var allDone = 0;
      await tester.pumpWidget(
        _app(storage: storage, page(key, onAllDone: () => allDone++)),
      );
      await _settle(tester);
      expect(find.text('2 of 2 done'), findsOneWidget);
      expect(allDone, 0);
    });

    testWidgets('hideWhenDone collapses a finished checklist', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('checklist:onboarding:tour');
      await storage.markShown('checklist:onboarding:real');
      await tester.pumpWidget(
        _app(storage: storage, page(key, hideWhenDone: true)),
      );
      await _settle(tester);
      expect(find.text('Get started'), findsNothing);
    });

    testWidgets('reset unticks items and forgets them in storage', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      final OvermarkChecklistController controller =
          OvermarkChecklistController(id: 'onboarding', storage: storage);
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(page(key, controller: controller)));
      await _settle(tester);
      await controller.complete('real');
      await controller.reset();
      await tester.pump();
      expect(find.text('0 of 2 done'), findsOneWidget);
      expect(await storage.hasShown('checklist:onboarding:real'), isFalse);
    });

    testWidgets('onStart runs before the tour', (WidgetTester tester) async {
      final GlobalKey key = GlobalKey();
      final List<String> log = <String>[];
      await tester.pumpWidget(
        _app(
          page(
            key,
            list: <OvermarkChecklistItem>[
              OvermarkChecklistItem(
                id: 'both',
                title: 'Both',
                onStart: (BuildContext context) => log.add('start'),
                steps: <OvermarkStep>[
                  OvermarkStep(anchorKey: key, title: 'After start'),
                ],
              ),
              OvermarkChecklistItem(
                id: 'only',
                title: 'Only start',
                onStart: (BuildContext context) => log.add('only'),
              ),
            ],
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(find.text('Both'));
      await _settle(tester);
      expect(log, <String>['start']);
      expect(find.text('After start'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Only start'));
      await tester.pumpAndSettle();
      expect(log, <String>['start', 'only']);
      expect(find.text('1 of 2 done'), findsOneWidget,
          reason: 'an item without steps waits for the app');
    });

    testWidgets('uses the scope storage when given only an id', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await tester.pumpWidget(_app(storage: storage, page(key)));
      await _settle(tester);
      await tester.tap(find.text('Take the tour'));
      await _settle(tester);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pumpAndSettle();
      expect(await storage.hasShown('checklist:onboarding:tour'), isTrue);
    });

    testWidgets('rows expose their state to screen readers', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('checklist:onboarding:real');
      await tester.pumpWidget(_app(storage: storage, page(key)));
      await _settle(tester);

      final SemanticsNode done =
          tester.getSemantics(find.text('Do the real thing'));
      final SemanticsNode open =
          tester.getSemantics(find.text('Take the tour'));
      // isSemantics replaces containsSemantics from Flutter 3.40; keep
      // containsSemantics for 3.27.
      expect(
        done,
        // ignore: deprecated_member_use
        containsSemantics(hasCheckedState: true, isChecked: true),
      );
      expect(
        open,
        // ignore: deprecated_member_use
        containsSemantics(
          hasCheckedState: true,
          isChecked: false,
          isButton: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('title and live count stay apart inside a list', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      await storage.markShown('checklist:onboarding:real');
      await tester.pumpWidget(
        _app(
          storage: storage,
          ListView(shrinkWrap: true, children: <Widget>[page(key)]),
        ),
      );
      await _settle(tester);

      final SemanticsNode title = tester.getSemantics(find.text('Get started'));
      final SemanticsNode count = tester.getSemantics(find.text('1 of 2 done'));
      expect(title.label, 'Get started');
      expect(
        title,
        // ignore: deprecated_member_use
        containsSemantics(isHeader: true),
      );
      expect(count.label, '1 of 2 done');
      expect(
        count,
        // ignore: deprecated_member_use
        containsSemantics(isLiveRegion: true),
      );
      semantics.dispose();
    });

    test('needs exactly one of id and controller', () {
      expect(
        () => OvermarkChecklist(items: const <OvermarkChecklistItem>[]),
        throwsAssertionError,
      );
    });
  });

  group('launcher', () {
    testWidgets('lists guides, runs the picked one, and marks it seen', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
      final List<OvermarkLauncherEntry> entries = <OvermarkLauncherEntry>[
        OvermarkLauncherEntry(
          title: 'Home tour',
          description: 'Two minutes.',
          tourId: 'home',
          steps: <OvermarkStep>[OvermarkStep(anchorKey: key, title: 'Home!')],
        ),
        OvermarkLauncherEntry(
          title: 'Other',
          steps: <OvermarkStep>[OvermarkStep(anchorKey: key, title: 'Other!')],
        ),
      ];
      await tester.pumpWidget(
        _app(
          storage: storage,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(key: key, width: 80, height: 40),
              OvermarkLauncherButton(entries: entries),
            ],
          ),
        ),
      );

      await tester.tap(find.byTooltip('Guides'));
      await tester.pumpAndSettle();
      expect(find.text('Guides'), findsWidgets);
      expect(find.text('Seen'), findsNothing);

      await tester.tap(find.text('Home tour'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));
      await _settle(tester);
      expect(find.text('Home!'), findsOneWidget);
      await tester.tap(find.byKey(OvermarkKeys.next));
      await tester.pumpAndSettle();
      expect(await storage.hasShown('home'), isTrue);

      await tester.tap(find.byTooltip('Guides'));
      await tester.pumpAndSettle();
      expect(find.text('Seen'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
      await tester.pumpAndSettle();
    });

    testWidgets('dismissing the sheet returns notShown', (
      WidgetTester tester,
    ) async {
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(_app(SizedBox(key: key, width: 40, height: 40)));
      final Future<OvermarkOutcome> result = Overmark.showLauncher(
        _contextOf(tester),
        entries: <OvermarkLauncherEntry>[
          OvermarkLauncherEntry(
            title: 'Only',
            steps: <OvermarkStep>[OvermarkStep(anchorKey: key, title: 'x')],
          ),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(await result, OvermarkOutcome.notShown);
    });

    testWidgets('an entry can just run code', (WidgetTester tester) async {
      await tester.pumpWidget(_app(const SizedBox()));
      var ran = 0;
      final Future<OvermarkOutcome> result = Overmark.showLauncher(
        _contextOf(tester),
        title: 'Help',
        entries: <OvermarkLauncherEntry>[
          OvermarkLauncherEntry(
            title: 'Open docs',
            icon: Icons.menu_book_outlined,
            onSelected: (BuildContext context) => ran++,
          ),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Help'), findsOneWidget);
      await tester.tap(find.text('Open docs'));
      await tester.pumpAndSettle();
      expect(ran, 1);
      expect(await result, OvermarkOutcome.notShown);
    });

    test('an entry needs steps or onSelected', () {
      expect(
        () => OvermarkLauncherEntry(title: 'Empty'),
        throwsAssertionError,
      );
    });
  });

  test('in-memory storage can forget one id', () async {
    final InMemoryOvermarkStorage storage = InMemoryOvermarkStorage();
    await storage.markShown('a');
    await storage.markShown('b');
    await storage.forget('a');
    expect(await storage.hasShown('a'), isFalse);
    expect(await storage.hasShown('b'), isTrue);
  });

  test('labels resolve the new placeholders', () {
    const OvermarkLabels labels = OvermarkLabels(
      beacon: 'Baru: {title}',
      checklistProgress: '{done}/{total} selesai',
    );
    expect(labels.beaconLabel('Ekspor'), 'Baru: Ekspor');
    expect(labels.checklist(1, 3), '1/3 selesai');
    expect(labels.copyWith(seen: 'Dilihat').seen, 'Dilihat');
  });
}
