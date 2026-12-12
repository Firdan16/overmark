# AGENTS.md

## Cursor Cloud specific instructions

This repository is the **`overmark`** Flutter/Dart package (a spotlight coach-mark
library) plus a runnable demo under `example/`. There is no backend, database, or
external service — it is a pure client-side Flutter library.

### Toolchain
- The **Flutter SDK (stable) lives at `$HOME/flutter`** and is added to `PATH` via
  `~/.bashrc` (`$HOME/flutter/bin`). If `flutter`/`dart` are not found in a
  non-login shell, either source `~/.bashrc` or call the binaries by full path
  (`$HOME/flutter/bin/flutter`). The SDK bundles Dart.
- The update script runs `flutter pub get` for the root package and the `example/`
  app. Also run it in `packages/overmark_prefs` (the optional
  shared_preferences companion package).

### Lint / test / build (standard commands, see `.github/workflows/ci.yaml`)
- Analyze: `flutter analyze` (run from repo root; currently clean).
- Test: `flutter test` (run from repo root; the widget suite is headless — no
  device or display needed).
- Package validation: `flutter pub publish --dry-run`.
- Tests also live in `example/test` and `packages/overmark_prefs/test`; CI runs
  all three.

### Non-obvious caveats
- **`packages/overmark_prefs`** depends on `overmark` from pub.dev and uses
  `pubspec_overrides.yaml` to build against this repo; the example uses a
  `dependency_overrides` entry for the same reason. Publish `overmark` before
  `overmark_prefs`; its own `publish --dry-run` fails until the matching
  `overmark` version is on pub.dev. `.pubignore` keeps `packages/` out of the
  `overmark` archive.
- **Supported range:** Flutter 3.27 / Dart 3.6 and newer. CI runs analyze and
  tests on 3.27.0, stable, and beta (beta may fail without blocking).
- **Formatting is checked on stable only**, because the formatter's output
  shifts between SDK releases. Format with the current stable `dart format`.
- **Material import:** `package:flutter/material.dart` is deprecated from
  Flutter 3.47. Library code imports it only through
  `lib/src/flutter_material.dart`; tests and the example add
  `// ignore: deprecated_member_use` on their import. Overmark 1.0 moves off it.
- **Running the demo app:** Chrome/web is the ready-to-use run target. Start it as
  a web dev server and open it in the browser:
  `cd example && flutter run -d web-server --web-port 8090 --web-hostname 0.0.0.0`
  (or `flutter run -d chrome`). First compile takes ~15-45s.
- **Linux desktop / Android are not set up.** `flutter doctor` flags a missing
  Android SDK and missing Linux desktop deps (`ninja-build`, `libgtk-3-dev`). Only
  install those if you specifically need a desktop/Android build; web is
  sufficient for running and demoing the example.
- **`OvermarkBeacon` pulses forever** while its dot is visible, so
  `pumpAndSettle` times out in any widget test that shows one. Wrap the test
  app in `MediaQuery(disableAnimations: true)` (see `_app` in
  `test/overmark_help_test.dart`) or pump fixed durations. The Still example's
  Focus tab has a beacon, so the same applies to tests that pump `HomePage`.
- **`OvermarkTheme(tapHint: true)` animates the same way** during action
  steps. Tests for `navigate` steps must pump frames (`pumpAndSettle` or a
  loop of short pumps, see `_run` in `test/overmark_smart_test.dart`): the
  tour waits for the page transition to stop moving, frame by frame.
- **Still calls `Overmark.showWhatsNew` at launch** (after the first-run
  announcement). A fresh install records the releases and shows nothing; the
  lab's "What's new" demo resets them to fake an update.
- Flutter web text can momentarily appear blank during a card's slide/fade
  transition; the text renders once the step settles (verify with a still
  screenshot, not a mid-animation frame).
