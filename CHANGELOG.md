## 0.5.0

Bantuan menetap: help that stays after day one. Nothing in 0.4 changes.

- **`OvermarkBeacon`** puts a small pulsing dot on a widget the user has not
  tried. Tapping the dot shows a one-step whisper tip; tapping the widget
  itself (not a drag) also retires it. The dot never flashes on load, stays
  when another tour holds the slot, has a 32px tap target, and is its own
  screen reader button ("New: Export"). `OvermarkBeacon.storageKey(id)` and
  `OvermarkBeacon.refreshAll()` bring dots back after a reset.
- **`OvermarkChecklist`** and **`OvermarkChecklistController`**: an onboarding
  card of tasks with a progress bar. Items run a tour (ticked only when it
  ends `completed`), run `onStart` first, or are ticked by the app with
  `controller.complete(itemId)`. `onAllDone` fires once, when the last item
  is ticked (not when an already-finished list loads); `hideWhenDone`,
  `reset()`, and colour, radius, and padding options. Rows are checkboxes
  for screen readers and the progress line is a live region.
- **Launcher**: `OvermarkLauncherButton` (a help icon button) and
  `Overmark.showLauncher` open a sheet that lists guides. Picking one runs
  its `onSelected` and tour and returns the outcome; entries with a `tourId`
  show a "Seen" badge and record the tour when it is finished there.
- **`OvermarkForgetfulStorage`**, an `OvermarkStorage` that can `forget(id)`.
  `InMemoryOvermarkStorage` implements it (its `reset()` still clears all),
  and so does `overmark_prefs` 0.5.0.
- `OvermarkLabels` gains `beacon`, `checklistProgress`, `launcherTitle`, and
  `seen`, with `beaconLabel()` and `checklist()` helpers.
- Beacons and checklists use the scope's storage under `beacon:<id>` and
  `checklist:<checklistId>:<itemId>`; keep tour ids off those prefixes.
- **Testing note:** a visible beacon pulses until it is retired, so
  `pumpAndSettle` never settles while one is on screen. Disable animations
  in the test's `MediaQuery` (the pulse then holds still) or pump fixed
  durations.
- Example: the Focus tab of Still has a "Get started with Still" checklist
  (tour, first session, Sessions tab, What's new), a beacon on the schedule,
  and a help button with three guides. Finishing the first-run tour or seeing
  the first-run announcement ticks the matching items. You → Data → Reset
  brings all of them back.

## 0.4.0

Ringkas: shorter tour code. Tours written for 0.3 keep working; see the one
rare source change at the end.

- **`OvermarkAnchor(id: ...)`** marks a widget as a tour target, and
  `OvermarkStep(anchorId: ...)` / `OvermarkFocus(anchorId: ...)` point at it,
  so there is no `GlobalKey` to pass around. On an action step, tapping the
  anchor completes the step by itself (drags and scrolls do not count); opt out
  with `completesAction: false`.
- **`OvermarkScope`** sets app-wide defaults for theme, labels, config,
  storage, announcement config and storage, and busy behaviour. Values passed
  to a call still win.
- **Queue**: `whenBusy: OvermarkWhenBusy.queue` (per call or on the scope)
  makes a tour or announcement asked for while another is showing wait its
  turn instead of returning `notShown`; `priority` orders the line.
  `Overmark.isBusy`, `queueLength`, and `clearQueue()` are new. The default
  is still `skip`.
- Tours and announcements now hold one shared slot from the moment they are
  called, including while waiting for the first anchor. A second `showOnce` or
  `showAnnouncementOnce` for the same id while the first is queued or showing
  returns `notShown`, and a queued `showOnce` re-checks its storage when its
  turn comes.
- **`overmark_prefs`**, a new optional package in `packages/overmark_prefs`:
  `PrefsOvermarkStorage` and `PrefsOvermarkAnnouncementStorage` backed by
  `shared_preferences`, with `reset` and a key prefix. Overmark itself still
  has no dependencies.
- Debug builds print a reminder when a tour has more than five steps.
- Example: `OvermarkScope` with `overmark_prefs` and a queue in `app.dart`;
  new Anchor ids and Queue lab demos; a widget test in the 0.4 style.
- **Source change**: `OvermarkStep.anchorKey` and `OvermarkFocus.anchorKey`
  are now nullable, because a step may name an `anchorId` instead. Creating
  steps is unchanged; code that *reads* `step.anchorKey` (for example in a
  `cardBuilder`) should use `step.anchorContext` instead. The `theme`,
  `labels`, and `config` parameters of `show` and `showOnce` are now nullable
  so the scope can fill them in; passing them works as before.

## 0.3.0

Kokoh: tours that screen readers can follow, events you can measure, and a
clean bill of health on current Flutter. Existing tours keep working without
changes.

- **Announcements** (`Overmark.showAnnouncement`, `showAnnouncementOnce`): a
  slide-up sheet for informational notes with custom items, once-only storage,
  accessibility semantics, and reduced-motion support. Announcements and tours
  never overlap.
- **Accessibility**: each step is read as one live-region announcement
  ("Step 2 of 5. Title. Message."); Back, Skip, and Next are buttons with a
  40px minimum height; progress dots are hidden from screen readers; the app
  behind a modal tour is hidden from them, except during action steps and in
  whisper mode so the real control stays reachable. New
  `OvermarkLabels.tour` and `OvermarkLabels.stepProgress` translate what is
  read out.
- **Large text**: the card's controls move onto their own line instead of
  overflowing.
- **Events**: `onEvent` on `show` and `showOnce` reports `tourStarted`,
  `stepShown`, `stepUnavailable`, `actionCompleted` (with time on the step),
  and `tourEnded` (with the outcome and total time). New optional
  `OvermarkStep.id` names steps in those events.
- **Testing**: `OvermarkKeys.next`, `previous`, `skip`, and `card` let widget
  tests find the default card's controls without matching label text.
- **Flutter support**: now requires Flutter 3.27 / Dart 3.6 (was 3.22 / 3.4).
  The framework Material import, deprecated in Flutter 3.47, is confined to one
  internal file until 1.0 moves to `material_ui`. CI covers the minimum,
  stable, and beta.
- **Fixes**: two `show` / `showOnce` calls made while the first was still
  waiting for its anchor could both push a tour, stacking two overlays; the
  second now returns `notShown`, and `showOnce` leaves that tour unmarked.
  Build output no longer ends up in the published package.
- **Example**: new Events and Labels demos, step ids on the home tour, and a
  widget test that drives a tour with `OvermarkKeys`. Lab tours now scroll
  back to the top first, so their opening step is no longer skipped when the
  lab is scrolled into view.

## 0.2.0

Teach by doing, calmer placement, and tours that keep up with real UI. New knobs
default off so existing tours keep the previous look.

- **Action steps** (`OvermarkStepGate.action`): the spotlight hole passes taps
  through to the real target; advance with `OvermarkController.completeAction`
  (or `OvermarkStepDetails.completeAction`). Next is hidden while awaiting.
- **Whisper mode** (`OvermarkPointerMode.whisper`): soft, non-blocking tips —
  taps pass through the scrim; the card stays interactive.
- **Anchor readiness**: steps wait for their anchor to mount (timeout + poll),
  with optional `prepare` for lazy lists. Failed steps are skipped instead of
  dropping silently. Between steps: Exit → Travel → Reveal — the card fades on
  the current hole, the list may scroll under a calm scrim, then the spotlight
  settles on the new target with a soft card entrance.
- **Scroll follow**: configurable `scrollAlignment`, `scrollDuration`, and
  `scrollCurve`; hole and card stay locked to the target while scrolling
  (rebuilds coalesced to one per frame).
- **Smart docking**: auto placement above / below / start / end (RTL-aware),
  keyboard-safe, with an optional leader line (`OvermarkTheme.showLeaderLine`).
- **Mark policy** on `showOnce`: `onStart` (default), `onComplete`, or
  `onAction`.
- **Default Back** via `OvermarkLabels.previous` and
  `OvermarkConfig.showPrevious`.
- **Lock system back** with `OvermarkConfig.dismissible: false`.
- **Optional polish** (off by default): card motion (`OvermarkCardMotion`),
  soft rim / glow / pulse, haptics (`OvermarkHaptics`).
- Example app rebuilt as **Still** (focus timer): lab demos for full tour,
  whisper, action, mark policies; Sessions tab for lazy-list + `prepare`.

## 0.1.2

- Fixed demo GIFs on pub.dev by using absolute image URLs in the README.

## 0.1.1

- Polished the example app and added demo GIFs to the README.

## 0.1.0

First release.

- `Overmark.show` runs a spotlight tour over any set of widgets, returning an
  `OvermarkOutcome` describing how it ended.
- `Overmark.showOnce` runs a tour a single time, backed by a pluggable
  `OvermarkStorage`.
- `OvermarkTheme` derives every colour and text style from the ambient
  `ThemeData`, so the tour is at home in light and dark apps, and `copyWith`
  overrides only what you name.
- `OvermarkConfig` covers tap-to-advance, the skip control, progress dots,
  animation timing, auto-scrolling, and back-gesture dismissal.
- Per-step overrides for shape, radius, padding, and a full `cardBuilder`
  replacement.
- `OvermarkController` drives a running tour from outside the card.
- Runs as a route, so the system back gesture ends the tour and the spotlight
  keeps up with rotation, resize, and scrolling.
- No dependencies beyond Flutter.
