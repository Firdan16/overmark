# overmark_prefs

`shared_preferences` storage for [Overmark](https://pub.dev/packages/overmark),
so `Overmark.showOnce` and `Overmark.showAnnouncementOnce` remember what a
user has seen across app launches.

Overmark itself has no dependencies; this small package is the optional
adapter.

## Install

```yaml
dependencies:
  overmark: ^0.5.0
  overmark_prefs: ^0.5.0
```

## Use

Set it once in an `OvermarkScope`:

```dart
OvermarkScope(
  storage: PrefsOvermarkStorage(),
  announcementStorage: PrefsOvermarkAnnouncementStorage(),
  child: MaterialApp(home: const HomePage()),
)
```

or pass it to a single call:

```dart
await Overmark.showOnce(
  context,
  tourId: 'home_tour_v1',
  storage: PrefsOvermarkStorage(),
  steps: steps,
);
```

`reset(id)` forgets a tour or announcement, for a "Replay tips" setting.
`PrefsOvermarkStorage` is also an `OvermarkForgetfulStorage`, so
`OvermarkChecklistController.reset()` and beacon resets clear their flags.
Pass `prefix` to keep flags apart, for example per signed-in user:
`PrefsOvermarkStorage(prefix: 'overmark.$userId.')`.

Keys default to `overmark_<tourId>` and `overmark_announcement_<id>`.
