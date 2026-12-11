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
  app; no other install steps are needed.

### Lint / test / build (standard commands, see `.github/workflows/ci.yaml`)
- Analyze: `flutter analyze` (run from repo root; currently clean).
- Test: `flutter test` (run from repo root; the widget suite is headless — no
  device or display needed).
- Package validation: `flutter pub publish --dry-run`.

### Non-obvious caveats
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
- Flutter web text can momentarily appear blank during a card's slide/fade
  transition; the text renders once the step settles (verify with a still
  screenshot, not a mid-animation frame).
