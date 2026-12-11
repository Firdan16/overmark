## Unreleased

- Added reusable informational announcements with slide-up presentation, custom
  items, once-only storage, accessibility semantics, and reduced-motion support.
- Announcements are independent from spotlight tours and do not add native widget
  or playground dependencies.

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
