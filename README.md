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
  widget; with an `OvermarkAnchor` the tap itself finishes the step.
- **Whisper when you need it.** Soft, non-blocking tips that do not freeze the
  rest of the UI.
- **Never two at once.** Tours and announcements share one slot; a busy call
  can skip or wait its turn in a priority queue.
- **Help that stays.** After day one, a pulsing beacon, an onboarding
  checklist, and a guides button keep help one tap away.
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
  overmark: ^0.6.0
  overmark_prefs: ^0.6.0 # optional: remember tours across launches
```

## Quick start

Wrap what you want to highlight in an `OvermarkAnchor`, then start a tour:

```dart
OvermarkAnchor(id: 'search', child: SearchBar(onTap: openSearch));
OvermarkAnchor(id: 'start', child: FilledButton(onPressed: start, child: const Text('Start')));

await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  steps: const <OvermarkStep>[
    OvermarkStep(anchorId: 'search', title: 'Find anything', message: 'Projects, notes, sessions.'),
    OvermarkStep(anchorId: 'start', title: 'Start a session', gate: OvermarkStepGate.action),
  ],
);
```

The second step waits until the user taps Start; the button still runs
`start` as usual. `showOnce` returns `notShown` on later calls, and the
outcome is otherwise `completed`, `skipped`, or `dismissed`.

Steps whose anchors are not mounted yet are waited on (see readiness below).
If nothing becomes ready in time, the tour is not shown.

### App-wide defaults

Put an `OvermarkScope` above your app once, so every call shares the same
look, copy, storage, and queueing:

```dart
OvermarkScope(
  theme: OvermarkTheme(buttonColor: brandBlue),
  labels: const OvermarkLabels(next: 'Lanjut', done: 'Selesai'),
  storage: PrefsOvermarkStorage(),                         // overmark_prefs
  announcementStorage: PrefsOvermarkAnnouncementStorage(), // overmark_prefs
  whenBusy: OvermarkWhenBusy.queue,
  child: MaterialApp(home: const HomePage()),
)
```

A value passed to a call wins over the scope, and the scope wins over the
package defaults. Scopes do not merge: a nested scope replaces the outer one
for its subtree.

### Anchors: ids or GlobalKeys

`OvermarkAnchor(id: ...)` and `OvermarkStep(anchorId: ...)` are the short
form. A `GlobalKey` still works, and each step takes exactly one of the two:

```dart
final GlobalKey searchKey = GlobalKey();
TextField(key: searchKey);

OvermarkStep(anchorKey: searchKey, title: 'Find your next book');
```

Ids only need to be unique among the anchors on screen; if two mounted
anchors share one, the most recently mounted is used. `OvermarkFocus` (extra
dimmed holes) accepts `anchorId` too.

## Action step recipe

Use an action gate when the user should press the real control, not Next.
With an anchor there is nothing to wire: a tap on the anchor completes the
step.

```dart
OvermarkAnchor(
  id: 'start',
  child: FilledButton(onPressed: startTimer, child: const Text('Start')),
);

await Overmark.show(
  context,
  steps: const <OvermarkStep>[
    OvermarkStep(
      anchorId: 'start',
      title: 'Start a session',
      message: 'Tap Start to begin.',
      gate: OvermarkStepGate.action,
    ),
  ],
);
```

A drag or scroll that starts on the anchor does not count as a tap. When the
action should only count later (say, after a confirm dialog), use
`OvermarkAnchor(completesAction: false, ...)` and call
`controller.completeAction()` yourself, which is also how it works with a
`GlobalKey` anchor:

```dart
final OvermarkController controller = OvermarkController();

FilledButton(
  key: startKey,
  onPressed: () {
    startTimer();                 // your real work
    controller.completeAction();  // advance the tour
  },
  child: const Text('Start'),
);

await Overmark.show(context, controller: controller, steps: steps);
```

While the gate is open, the hole passes taps through to the button, Next is
hidden, and `controller.next()` is a no-op. Skip, Back, and `finish()` still
work.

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

A lazy list unmounts rows that are far off screen, so their anchors are not
found until the list scrolls back; `prepare` is where to do that scroll.
Configure timeouts on `OvermarkConfig` (`readinessTimeout`,
`readinessInterval`) or per step with `readinessTimeout`. In debug builds
Overmark prints a reminder when a tour has more than five steps; long tours
are usually abandoned half way.

## Show it only once

`showOnce` is the usual first-run pattern. Without a storage it remembers for
the current launch only:

```dart
await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  steps: steps,
);
```

To remember across launches, add the
[`overmark_prefs`](packages/overmark_prefs) package and pass its storage, or
set it once on an `OvermarkScope`:

```dart
await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  storage: PrefsOvermarkStorage(),
  steps: steps,
);
```

`PrefsOvermarkStorage().reset('home_tour_v1')` forgets a tour again, for a
"Replay tips" setting. Any other store works too: implement
`OvermarkStorage` (two methods, `hasShown` and `markShown`).

A second `showOnce` for the same `tourId` while the first is still queued or
showing returns `notShown`.

### Mark policy

| Policy | When the tour is recorded as shown |
| --- | --- |
| `onStart` (default) | After the first step is ready, just before the route is pushed |
| `onComplete` | Only when the outcome is `completed` |
| `onAction` | On the first completed action step (or on complete if there is no action step) |

```dart
await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  markPolicy: OvermarkMarkPolicy.onComplete,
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

## Help that stays

Tours teach on day one. These three keep help close after that. They use the
storage of the surrounding `OvermarkScope` (or one you pass), so progress
survives restarts with `overmark_prefs`.

### Beacons

`OvermarkBeacon` puts a small pulsing dot on a widget the user has not tried
yet. Tapping the dot shows a one-step whisper tip about it; tapping the widget
itself means the user found it, so the dot goes away either way, for good.

```dart
OvermarkBeacon(
  id: 'export_v1',
  title: 'Export',
  message: 'Share a summary of your week.',
  child: ExportButton(),
)
```

- The dot sits inside the child's corner (`alignment`, default top end), so
  it scrolls and clips with it. Its tap target is 32px (`tapTargetSize`).
- `markSeenOnChildTap: false` keeps the dot until the dot itself is tapped;
  drags and scrolls never count. `enabled: false` hides it, for example
  until the feature is unlocked.
- Screen readers hear a button named "New: Export"
  (`OvermarkLabels.beacon`).
- If another tour is showing, a tap on the dot does nothing and the dot
  stays.
- To bring dots back (a "reset tips" setting), forget their keys and refresh:

  ```dart
  await storage.forget(OvermarkBeacon.storageKey('export_v1'));
  OvermarkBeacon.refreshAll();
  ```

The pulse repeats while the dot is visible (it holds still when the system
asks for reduced motion), so in widget tests either set
`MediaQuery(disableAnimations: true)` or pump fixed durations instead of
`pumpAndSettle`.

### Onboarding checklist

`OvermarkChecklist` is a card of a few tasks with progress. An item can run a
tour (finishing it ticks the item), do something first with `onStart` (open a
tab, show a sheet), or wait for the app to tick it when the user really does
the task.

```dart
final checklist = OvermarkChecklistController(id: 'onboarding');

OvermarkChecklist(
  controller: checklist,
  title: 'Get started',
  hideWhenDone: true,
  onAllDone: () => showSnackBar('All set!'),
  items: <OvermarkChecklistItem>[
    OvermarkChecklistItem(
      id: 'tour',
      title: 'Take the quick tour',
      icon: Icons.explore_outlined,
      steps: homeTour,
    ),
    const OvermarkChecklistItem(
      id: 'first_session',
      title: 'Start your first session',
      description: 'Ticks itself when you press Start.',
    ),
    OvermarkChecklistItem(
      id: 'history',
      title: 'Look through your history',
      onStart: (context) => openHistoryTab(),
    ),
  ],
);

// Wherever the real task happens:
checklist.complete('first_session');
```

- Pass an `id` instead of a `controller` when nothing outside the card ticks
  items. Give the controller a `storage` if you call `complete` before the
  card is built.
- An item with `steps` is ticked only when its tour ends `completed`; a
  skipped tour leaves it open. An item with only `onStart` is yours to tick.
- `onAllDone` fires once, when the last item is ticked. Loading a checklist
  that was already complete does not fire it again.
- `checklist.reset()` unticks everything and, with an
  `OvermarkForgetfulStorage` (the in-memory default and `overmark_prefs`
  both are), forgets it in storage too.
- Each row is read as a checkbox with its state (and as a button when it
  has `steps` or `onStart`; rows without either are not tappable), and the
  progress line ("2 of 4 done", `OvermarkLabels.checklistProgress`) is a live
  region.
- Restyle with `backgroundColor`, `accentColor`, `radius`, and `padding`.

### Guides launcher

A help button that lists the tours of a screen, so users can replay one any
time:

```dart
AppBar(
  actions: <Widget>[
    OvermarkLauncherButton(
      entries: <OvermarkLauncherEntry>[
        OvermarkLauncherEntry(
          title: 'Tour of this screen',
          icon: Icons.explore_outlined,
          tourId: 'home_tour_v1', // same id as your showOnce call
          steps: homeTour,
        ),
        OvermarkLauncherEntry(
          title: 'Keyboard shortcuts',
          onSelected: (context) => showShortcuts(context),
        ),
      ],
    ),
  ],
)
```

`Overmark.showLauncher(context, entries: ...)` opens the same sheet from your
own button and returns how the picked guide ended (`notShown` if the sheet was
dismissed). An entry with a `tourId` shows a "Seen" badge once that tour is
recorded in storage, and finishing it from the launcher records it.

### Storage keys

Beacons, checklists, usage signals, and What's New keep their progress in the
same `OvermarkStorage` as tours:

| Key | Written by |
| --- | --- |
| `beacon:<id>` | `OvermarkBeacon` |
| `checklist:<checklistId>:<itemId>` | `OvermarkChecklist` |
| `used:<featureId>` | `Overmark.markUsed`, `OvermarkAnchor(marksUsed: true)` |
| `whatsnew:started`, `whatsnew:<version>` | `Overmark.showWhatsNew` |

Keep tour ids from starting with those prefixes.
`InMemoryOvermarkStorage.reset()` clears everything at once; with
`overmark_prefs`, forget the keys you want back
(`OvermarkBeacon.storageKey(id)`, `checklist.reset()`,
`Overmark.forgetUsed(context, id)`).

## Smarter tours

New in 0.6: skip what the user already knows, teach by doing, follow the user
to another page, and tell them what changed in an update.

### Skip what they already know

`visibleIf` decides whether a step belongs in this run. It may be async, and
runs once when the tour starts:

```dart
OvermarkStep(
  anchorId: 'export',
  title: 'Export to PDF',
  visibleIf: (context) => Plan.of(context).isPro,
)
```

Usage signals cover the common case, "don't explain a feature they have
used". Record a use with `Overmark.markUsed(context, 'search')`, or let an
anchor do it on a tap (drags and scrolls do not count):

```dart
OvermarkAnchor(id: 'search', marksUsed: true, child: searchField)

OvermarkStep(anchorId: 'search', skipIfUsed: 'search', title: 'Search')
```

`Overmark.hasUsed` reads a signal and `Overmark.forgetUsed` clears it (with a
storage that can forget, such as the default or `overmark_prefs`). Uses go to
the scope's storage, or to this app launch without one.

Hidden steps are left out of the run, so "Step 1 of 2", the event indexes,
and the dots count only the steps the user sees. A `visibleIf` that throws
hides its step and reports the error through `FlutterError.reportError`. When
every step is hidden the tour returns `notShown`, and `showOnce` does not
record it, so it can appear once there is something to teach.

### Teach by typing

An input step waits until the user types in a real text field. Pass the
field's controller; Next appears once `inputComplete` returns true (by
default, any text that is not blank):

```dart
OvermarkStep(
  anchorId: 'search',
  title: 'Search for a project',
  gate: OvermarkStepGate.input,
  inputController: searchController,
  inputComplete: (text) => text.trim().length >= 2,
)
```

Taps reach the field through the spotlight for the whole step, tapping the
scrim does not advance it, and the keyboard closes when the tour moves on.
Completing the step fires `actionCompleted`, so `showOnce(markOn:
OvermarkMarkPolicy.onAction)` records it, and `controller.completeAction()`
works here too. If a field starts out filled in, the step is complete at once.

### Steps on another page

Give a step a `navigate` hook that opens its page. The tour closes, runs the
hook, waits for the anchor to appear and the page transition to settle, and
carries on there:

```dart
OvermarkStep(
  anchorId: 'filters',
  title: 'Filters',
  navigate: (context) async {
    unawaited(Navigator.of(context).pushNamed('/sessions'));
  },
)
```

Do not `await` a push: it completes only when that page is popped. Back is
hidden on the step after a page change, since the step before it lives on
the page underneath. If the new page never shows the anchor, the tour ends as
`completed`; if `navigate` throws, its step is skipped. The hook gets a
context that is still mounted even when the first page was replaced.

### Tap hint

Set `OvermarkTheme(tapHint: true)` to draw a small hand tapping the spotlight
on action steps. `tapHintColor` and `tapHintSize` restyle it. The hand holds
still when the system asks for less motion, and screen readers never see it.

### What's New

Keep your release notes in code and call `Overmark.showWhatsNew` at launch:

```dart
await Overmark.showWhatsNew(
  context,
  currentVersion: packageInfo.version, // e.g. from package_info_plus
  releases: <OvermarkRelease>[
    OvermarkRelease(
      version: '1.3.0',
      items: <OvermarkAnnouncementItem>[historyItem],
    ),
    OvermarkRelease(
      version: '1.4.0',
      title: 'Plan your day faster',
      items: <OvermarkAnnouncementItem>[blocksItem],
      tour: <OvermarkStep>[blocksStep],
    ),
  ],
);
```

- A fresh install sees nothing: the first call records every release up to
  `currentVersion` as seen. Pass `showOnFirstRun: true` to show the current
  release anyway (for example when What's New ships in an update).
- After an update the user sees every release they missed in one sheet,
  newest first. Releases newer than `currentVersion` wait for their version.
  Build numbers (`+20`) and a leading `v` are ignored.
- When a shown release has a tour, the button reads "Show me"
  (`OvermarkLabels.whatsNewTour`) and runs the tours; dismissing the sheet
  skips them. Shown releases are remembered either way.
- It shares the slot with tours (`whenBusy`, `priority`) and returns an
  `OvermarkWhatsNewResult` with the sheet's outcome, the tour's outcome, and
  the versions shown.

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

With `tapHint` on, the hand repeats until the action step is done, so
`pumpAndSettle` never settles during that step. Disable animations in the
test's `MediaQuery` (the hand then holds still), find it with
`OvermarkKeys.tapHint`, or pump fixed durations. Tours with a `navigate` step
need the page transition to run: pump frames (or `pumpAndSettle`) rather than
a single long `pump`.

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

## One at a time, or in line

Only one tour or announcement shows at once. What happens to a call made
while another is up, or still waiting for its first anchor, depends on
`whenBusy` (per call, or on the `OvermarkScope`):

| `whenBusy` | A busy call |
| --- | --- |
| `OvermarkWhenBusy.skip` (default) | Returns `notShown` straight away, as in 0.3 |
| `OvermarkWhenBusy.queue` | Waits its turn and shows when everything ahead has closed |

```dart
// Release notes can wait for the first-run tour to finish.
Overmark.showAnnouncementOnce(
  context,
  announcement: whatsNew,
  whenBusy: OvermarkWhenBusy.queue,
  priority: -1,
);
```

`priority` orders the waiting line: higher first, ties in call order. It does
not interrupt what is already showing, and the first call to find the slot
free takes it, so when two calls race (both waiting on storage, say), start
the one that must come first and queue the other. `showOnce` checks its
storage again when its turn comes, so a tour marked shown in the meantime is
skipped.

`Overmark.isShowing` says whether a tour is on screen, `Overmark.isBusy`
whether anything holds the slot, and `Overmark.queueLength` how many calls are
waiting. `Overmark.clearQueue()` drops the waiting calls (they return
`notShown`), for example on sign-out.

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

- An `OvermarkScope` in `app.dart` with `overmark_prefs` storage and a
  queue, so the first-run tour and the "Widgets are ready" announcement never
  collide.
- **Anchor ids** (lab, New in 0.4): a tour over `OvermarkAnchor` ids whose
  action step ends when Start session is tapped, with no `completeAction`
  wiring.
- **Queue** (lab, New in 0.4): two tours and an announcement asked for at
  once, shown in priority order.
- A first-run tour with an action step, built with `GlobalKey`s to show the
  older style still works.
- Lab demos for whisper mode, action steps, a custom dark card, no leader
  line, a locked back gesture, and the `onComplete` / `onAction` mark
  policies.
- **Events**: runs the full tour with `onEvent` and then lists every event it
  reported.
- **Labels**: a tour in Indonesian, including the step announcement screen
  readers hear (`OvermarkLabels.tour` and `stepProgress`).
- **Help that stays** (New in 0.5, on the Focus tab): a "Get started with
  Still" checklist whose items run the tour, wait for the first session, open
  the Sessions tab, and show the announcement; a beacon on the schedule; and a
  help button in the header listing three guides. You → Data → Reset brings
  all of them back.
- **New in 0.6** (lab): "Type to go" waits for two letters in the search
  field; "Skip if used" drops the steps for search, the schedule, and Start
  session once you have used them; "Next page" carries a tour onto the
  Sessions page; "Tap hint" shows the hand on Start session; and "What's new"
  pretends Still just updated from 1.2 to 1.4. At launch Still calls
  `showWhatsNew` for real, so a fresh install sees nothing.
- An announcement sheet ("Widgets are ready" on the You tab).
- A Sessions tab for lazy lists with `prepare` and scroll-follow.
- [`example/test/tour_keys_test.dart`](example/test/tour_keys_test.dart):
  widget tests that drive a tour with `OvermarkKeys`, check its events, and
  use a scope with anchor ids.

```sh
cd example
flutter run
```

## Looking ahead

The roadmap lives in [`doc/PACKAGES.md`](doc/PACKAGES.md): 1.0 freezes the
API, moves to Flutter 3.47, and adds golden tests.

## License

MIT
