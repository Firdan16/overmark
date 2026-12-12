## 0.6.0

- Works with Overmark 0.6's usage signals (`used:<featureId>`) and What's New
  (`whatsnew:<version>`): both are kept across launches, and
  `Overmark.forgetUsed` clears a signal.
- Requires `overmark` 0.6.0.

## 0.5.0

- `PrefsOvermarkStorage` implements `OvermarkForgetfulStorage` (`forget`), so
  `OvermarkChecklistController.reset` and beacon resets work with it.
- Requires `overmark` 0.5.0.

## 0.4.0

- First release: `PrefsOvermarkStorage` and `PrefsOvermarkAnnouncementStorage`
  keep once-only tours and announcements shown across launches, with a
  configurable key prefix and `reset`.
