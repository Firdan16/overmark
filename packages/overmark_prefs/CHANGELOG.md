## 0.5.0

- `PrefsOvermarkStorage` implements `OvermarkForgetfulStorage` (`forget`), so
  `OvermarkChecklistController.reset` and beacon resets work with it.
- Requires `overmark` 0.5.0.

## 0.4.0

- First release: `PrefsOvermarkStorage` and `PrefsOvermarkAnnouncementStorage`
  keep once-only tours and announcements shown across launches, with a
  configurable key prefix and `reset`.
