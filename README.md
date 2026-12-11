# Overmark

Spotlight coach marks for Flutter onboarding tours. Dim the screen, cut a hole
around a widget, explain it in a card, move on to the next one — or wait until
the user actually taps the highlighted control.

[![pub package](https://img.shields.io/pub/v/overmark.svg)](https://pub.dev/packages/overmark)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

<p align="center">
  <img src="https://raw.githubusercontent.com/Firdan16/overmark/main/doc/action_example.gif" alt="Action step — tap the real control to advance" width="240" />
  &nbsp;&nbsp;
  <img src="https://raw.githubusercontent.com/Firdan16/overmark/main/doc/whisper_example.gif" alt="Whisper mode — soft non-blocking tips" width="240" />
</p>

<p align="center">
  <sub>Action step · Whisper tips</sub>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/Firdan16/overmark/main/doc/scrollable_item_example.gif" alt="Lazy list — prepare, scroll, then reveal" width="240" />
</p>

<p align="center">
  <sub>Lazy list + prepare</sub>
</p>

- **No dependencies.** Just Flutter. Nothing is pulled into your app.
- **Teach by doing.** Action steps pass taps through the hole to the real
  widget and wait for `completeAction`.
- **Whisper when you need it.** Soft, non-blocking tips that do not freeze the
  rest of the UI.
- **Fits any theme.** Every colour and text style falls back to the ambient
  `ThemeData`, so the default look is neutral in light and dark alike.
- **Customisable to the pixel.** Restyle through `OvermarkTheme`, or replace the
  card entirely with your own widget.
- **Behaves like a real route.** The system back gesture ends the tour, and the
  call returns a future telling you how it ended.
- **Works with screen readers.** TalkBack and VoiceOver read each step as it
  appears, focus stays inside the tour, and the controls reflow at large text
  sizes.
- **Keeps up.** The spotlight tracks its anchor through rotation, resize, and
  scrolling, waits for lazy-list items to mount, and docks the card around the
  hole with an optional leader line.

## Install

```yaml
dependencies:
  overmark: ^0.3.0
```

## Quick start

Attach a `GlobalKey` to each widget you want to highlight, then start a tour.

```dart
import 'package:overmark/overmark.dart';

final GlobalKey searchKey = GlobalKey();
final GlobalKey shelfKey = GlobalKey();

// ...

TextField(key: searchKey);

// ...

final OvermarkOutcome outcome = await Overmark.show(
  context,
  steps: <OvermarkStep>[
    OvermarkStep(
      anchorKey: searchKey,
      title: 'Find your next book',
      message: 'Search by title, author, or topic.',
    ),
    OvermarkStep(
      anchorKey: shelfKey,
      title: 'Tap any cover',
      message: 'Every book is a short visual summary.',
    ),
  ],
);
```

Steps whose anchors are not mounted yet are waited on (see readiness below).
If nothing becomes ready in time, the tour is not shown.

`outcome` is one of `completed`, `skipped`, `dismissed`, or `notShown`.

## Action step recipe

Use an action gate when the user should press the real control — not Next.

```dart
final GlobalKey startKey = GlobalKey();
final OvermarkController controller = OvermarkController();

FilledButton(
  key: startKey,
  onPressed: () {
    startTimer();                 // your real work
    controller.completeAction();  // advance the tour
  },
  child: const Text('Start'),
);

await Overmark.show(
  context,
  controller: controller,
  steps: <OvermarkStep>[
    OvermarkStep(
      anchorKey: startKey,
      title: 'Start a session',
      message: 'Tap Start to begin.',
      gate: OvermarkStepGate.action,
    ),
  ],
);
```

While the gate is open, the hole passes taps through to the button, Next is
hidden, and `controller.next()` is a no-op. Call `completeAction` from the
control's `onPressed` / `onTap` after your real work. Skip, Back, and
`finish()` still work.

## Readiness & lazy lists

Anchors that are not laid out yet are polled until they appear (default 3s).
For list items that need a scroll first, use `prepare`:

```dart
OvermarkStep(
  anchorKey: itemKey,
  title: 'Pinned item',
  message: 'Scrolls into view before the spotlight lands.',
  prepare: (BuildContext context) async {
    await Scrollable.ensureVisible(
      itemKey.currentContext!,
      alignment: 0.5,
    );
  },
)
```

Configure timeouts on `OvermarkConfig` (`readinessTimeout`,
`readinessInterval`) or per step with `readinessTimeout`.

## Show it only once

`showOnce` is the usual first-run pattern. Without a storage it remembers for the
current launch only:

```dart
await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  steps: steps,
);
```

To remember across launches, hand it somewhere to write. Overmark has no
dependencies, so the adapter lives in your app — with `shared_preferences` it is
six lines:

```dart
class PrefsOvermarkStorage implements OvermarkStorage {
  @override
  Future<bool> hasShown(String tourId) async =>
      (await SharedPreferences.getInstance()).getBool('tour_$tourId') ?? false;

  @override
  Future<void> markShown(String tourId) async =>
      (await SharedPreferences.getInstance()).setBool('tour_$tourId', true);
}

await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  storage: PrefsOvermarkStorage(),
  steps: steps,
);
```

### Mark policy

| Policy | When the tour is recorded as shown |
| --- | --- |
| `onStart` (default) | After the first step is ready, just before the route is pushed |
| `onComplete` | Only when the outcome is `completed` |
| `onAction` | On the first `completeAction` (or on complete if there is no action step) |

```dart
await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  markPolicy: OvermarkMarkPolicy.onComplete,
  storage: PrefsOvermarkStorage(),
  steps: steps,
);
```

Bumping the `tourId` (`home_tour_v2`) is how you re-run a tour after redesigning
a screen.

## Theming

Leave a field null and it is derived from `Theme.of(context)`. Set only what you
want to change:

```dart
await Overmark.show(
  context,
  theme: OvermarkTheme(
    scrimColor: const Color(0xFF1B0E2B).withAlpha(220),
    spotlightBorderColor: const Color(0xFFFFC857),
    spotlightRadius: 28,
    cardRadius: 28,
    buttonColor: const Color(0xFFFFC857),
  ),
  steps: steps,
);
```

| Group | Fields |
| --- | --- |
| Spotlight | `scrimColor`, `spotlightBorderColor`, `spotlightBorderWidth`, `spotlightRadius`, `spotlightPadding` |
| Card | `cardColor`, `cardRadius`, `cardPadding`, `cardMargin`, `cardGap`, `cardShadows` |
| Card motion | `cardMotion` (`none` / `fade` / `fadeSlide` / `fadeScale`) — optional |
| Leader | `showLeaderLine`, `leaderLineColor`, `leaderLineWidth` |
| Text | `titleStyle`, `messageStyle`, `skipStyle`, `buttonLabelStyle` |
| Button | `buttonColor`, `buttonPadding`, `buttonRadius` |
| Progress dots | `indicatorSize`, `indicatorSpacing`, `indicatorColor`, `indicatorActiveColor` |

Translate the controls with `OvermarkLabels`:

```dart
labels: const OvermarkLabels(
  next: 'Lanjut',
  previous: 'Kembali',
  skip: 'Lewati',
  done: 'Mengerti',
  tour: 'Tur panduan',                         // read by screen readers
  stepProgress: 'Langkah {current} dari {total}', // read with each step
),
```

## Behaviour

```dart
config: const OvermarkConfig(
  advanceOnBarrierTap: true,   // tap scrim to move on (ignored during action gates / whisper)
  showSkip: true,
  showPrevious: true,          // Back on the default card
  showIndicator: true,
  animationDuration: Duration(milliseconds: 320),
  animationCurve: Curves.easeOutCubic,
  ensureVisible: true,
  scrollAlignment: 0.5,        // 0.0 leading, 0.5 center
  readinessTimeout: Duration(seconds: 3),
  placement: OvermarkCardPlacement.auto,
  dismissible: true,           // false locks system / gesture back until Skip, Next, or finish
  useRootNavigator: true,
  pointerMode: OvermarkPointerMode.modal, // or .whisper for non-blocking tips
  haptics: OvermarkHaptics.off,           // .selection or .light
),
```

### Whisper mode

```dart
// Non-blocking tip — taps pass through the scrim; the card stays interactive.
await Overmark.show(
  context,
  config: const OvermarkConfig(pointerMode: OvermarkPointerMode.whisper),
  theme: OvermarkTheme(scrimColor: Colors.black.withAlpha(55)),
  steps: steps,
);
```

Hide the arrow between the card and the spotlight with theme:

```dart
theme: const OvermarkTheme(showLeaderLine: false),
```

With `dismissible: false`, the system back button and iOS/Android back gesture do
not end the tour. The user still leaves through Skip, Next/Done, `completeAction`,
or `controller.finish()`.

## Per-step overrides

Any step can override the spotlight shape, corner radius, padding, gate, and
prepare callback:

```dart
OvermarkStep(
  anchorKey: profileTabKey,
  title: 'Your progress',
  message: 'Streaks and stats live here.',
  shape: OvermarkShape.circle,
  padding: const EdgeInsets.all(12),
)
```

## Your own card

When theming is not enough, replace the card for a step. You get the tour state
and the navigation callbacks — including `isAwaitingAction` and
`completeAction`:

```dart
OvermarkStep(
  anchorKey: shelfKey,
  cardBuilder: (BuildContext context, OvermarkStepDetails details) {
    return MyCard(
      step: details.index + 1,
      of: details.stepCount,
      isLast: details.isLast,
      awaitingAction: details.isAwaitingAction,
      anchor: details.anchorRect,
      onNext: details.next,
      onBack: details.previous,
      onClose: details.skip,
      onActionDone: details.completeAction,
    );
  },
)
```

## Announcements

For "what's new" notes that do not point at a widget, show an announcement: a
sheet that slides up from the bottom and lists a few items.

```dart
await Overmark.showAnnouncementOnce(
  context,
  storage: PrefsAnnouncementStorage(), // your OvermarkAnnouncementStorage
  announcement: OvermarkAnnouncement(
    id: 'release_1_4',
    eyebrow: 'New in 1.4',
    title: 'Sessions got smarter',
    message: 'Two small changes to how you plan your day.',
    items: <OvermarkAnnouncementItem>[
      OvermarkAnnouncementItem(
        id: 'pin',
        title: 'Pin a session',
        description: 'Keep your favourite block at the top.',
        icon: Icons.push_pin_outlined,
      ),
    ],
  ),
);
```

`showAnnouncement` shows it every time. Announcements and tours never overlap:
whichever starts second returns `notShown`. Restyle the sheet with
`OvermarkAnnouncementConfig`.

## Accessibility

Tours work with TalkBack and VoiceOver out of the box:

- Each step is read as one announcement, for example "Step 2 of 5. Start a
  session. Tap Start to begin." Translate it with
  `OvermarkLabels.stepProgress`.
- Back, Skip, and Next are exposed as buttons with a 40px minimum height; the
  progress dots are hidden because the progress is already read out.
- While a modal step is showing, the app behind the scrim is hidden from the
  screen reader. During an action step, and in whisper mode, it stays
  reachable so the user can press the real control.
- At large text sizes the controls move onto their own line instead of
  overflowing the card.
- Animations already respect the system's reduce-motion setting.

A custom `cardBuilder` card is yours to label; wrap its copy in
`Semantics(liveRegion: true, ...)` to keep the announcement.

## Analytics events

Overmark sends nothing anywhere. Pass `onEvent` to learn where users drop off
and forward the events to your own analytics:

```dart
await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  onEvent: (OvermarkEvent event) {
    analytics.log('tour_${event.type.name}', <String, Object?>{
      'tour': event.tourId,
      'step': event.stepId ?? event.stepIndex,
      'outcome': event.outcome?.name,
      'ms': event.elapsed?.inMilliseconds,
    });
  },
  steps: <OvermarkStep>[
    OvermarkStep(id: 'search', anchorKey: searchKey, title: 'Search'),
    OvermarkStep(id: 'start', anchorKey: startKey, title: 'Start',
        gate: OvermarkStepGate.action),
  ],
);
```

| Event | When | Useful fields |
| --- | --- | --- |
| `tourStarted` | The tour is pushed | `stepIndex`, `stepCount` |
| `stepShown` | A step's spotlight lands | `stepIndex`, `stepId` |
| `stepUnavailable` | A step is passed over because its anchor never appeared | `stepIndex`, `stepId` |
| `actionCompleted` | The user completes an action gate | `elapsed` on that step |
| `tourEnded` | The tour closes, however it closes | `outcome`, `elapsed` for the tour, last `stepIndex` |

Give steps an `id` so your numbers stay comparable when you add or reorder
steps.

`onEvent` is an observer: if it throws, the error is reported through
`FlutterError.reportError` and the tour carries on.

## Testing your tours

The default card's controls carry keys from `OvermarkKeys`, so widget tests
do not depend on label text:

```dart
final Future<OvermarkOutcome> tour = Overmark.show(context, steps: steps);
await tester.pumpAndSettle();

await tester.tap(find.byKey(OvermarkKeys.next));
await tester.pumpAndSettle();
await tester.tap(find.byKey(OvermarkKeys.next)); // "Got it" on the last step
await tester.pumpAndSettle();

expect(await tour, OvermarkOutcome.completed);
```

`OvermarkKeys.previous`, `OvermarkKeys.skip`, and `OvermarkKeys.card` are there
too. To skip the taps, drive the tour with an `OvermarkController`.

## Driving the tour yourself

```dart
final OvermarkController controller = OvermarkController();

Overmark.show(context, controller: controller, steps: steps);

controller.next();
controller.previous();
controller.completeAction();
controller.skip();
controller.finish();
```

Callbacks are available too: `onStepChanged`, `onSkip`, `onFinish`, and
`onEvent`.

## One at a time

Only one tour or announcement shows at once. A call made while another is
showing, or while another is still waiting for its first anchor, returns
`OvermarkOutcome.notShown` (or `OvermarkAnnouncementOutcome.notShown`), and
`showOnce` leaves that tour unmarked so it can run later. Check
`Overmark.isShowing` if you need to know before calling.

## Version support

| | |
| --- | --- |
| Dart | `>=3.6.0 <4.0.0` |
| Flutter | `>=3.27.0` |
| Package platforms | Android, iOS, web, macOS, Windows, Linux |

Widget tests run in CI on the oldest supported Flutter, on current stable, and
on beta as an early warning.

Flutter 3.47 moved Material into `package:material_ui`. Overmark 0.x keeps
using the framework's Material library so it still runs on older Flutter; 1.0
will make the move and raise the minimum to Flutter 3.47.

## Example

A runnable demo lives in [`example/`](example) (**Still** — a focus timer).
The GIFs above were recorded from that app. It shows:

- A first-run tour with an action step (`showOnce` with a
  `shared_preferences` storage adapter).
- Lab demos for whisper mode, action steps, a custom dark card, no leader
  line, a locked back gesture, and the `onComplete` / `onAction` mark
  policies.
- **Events**: runs the full tour with `onEvent` and then lists every event it
  reported.
- **Labels**: a tour in Indonesian, including the step announcement screen
  readers hear (`OvermarkLabels.tour` and `stepProgress`).
- An announcement sheet ("Widgets are ready" on the You tab).
- A Sessions tab for lazy lists with `prepare` and scroll-follow.
- [`example/test/tour_keys_test.dart`](example/test/tour_keys_test.dart):
  a widget test that drives a tour with `OvermarkKeys` and checks its events.

```sh
cd example
flutter run
```

## Looking ahead

The roadmap lives in [`doc/PACKAGES.md`](doc/PACKAGES.md): 0.4 trims the API
(`OvermarkScope`, id-based anchors, one queue for tours and announcements),
0.5 adds help that stays after day one (beacons, an onboarding checklist, a
tour launcher), 0.6 adds What's New and conditional steps, and 1.0 freezes the
API.

## License

MIT
