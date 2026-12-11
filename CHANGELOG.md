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
