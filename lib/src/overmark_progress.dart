import 'package:flutter/widgets.dart';

import 'overmark_scope.dart';
import 'overmark_storage.dart';

/// Where tours, beacons and checklists remember things when neither the call
/// nor an `OvermarkScope` names a storage: for this app launch only.
///
/// Internal; not exported from the package.
final InMemoryOvermarkStorage overmarkSessionStorage =
    InMemoryOvermarkStorage();

/// Bumped when stored progress may have changed outside a widget's own
/// actions (for example after a "Replay tips" reset), so beacons and
/// checklists read their storage again.
///
/// Internal; apps call `OvermarkBeacon.refreshAll()` or
/// `OvermarkChecklistController.reload()`.
final ValueNotifier<int> overmarkProgressEpoch = ValueNotifier<int>(0);

/// Storage key for the beacon named [id].
String overmarkBeaconKey(String id) => 'beacon:$id';

/// Storage key for [itemId] of the checklist named [checklistId].
String overmarkChecklistKey(String checklistId, String itemId) =>
    'checklist:$checklistId:$itemId';

/// Storage key recording that the user has used the feature [featureId].
String overmarkUsageKey(String featureId) => 'used:$featureId';

/// Storage key recording that What's New has seen [version].
String overmarkWhatsNewKey(String version) => 'whatsnew:$version';

/// Storage key set the first time What's New runs on a device.
const String overmarkWhatsNewStartedKey = 'whatsnew:started';

/// The storage that usage signals use from [context]: [storage], else the
/// nearest `OvermarkScope`'s, else this launch's session storage.
OvermarkStorage overmarkUsageStorage(
  BuildContext context, [
  OvermarkStorage? storage,
]) =>
    storage ??
    OvermarkScope.maybeOf(context)?.storage ??
    overmarkSessionStorage;

/// Records that the user has used [featureId]. See `Overmark.markUsed`.
Future<void> overmarkMarkUsed(
  BuildContext context,
  String featureId, [
  OvermarkStorage? storage,
]) =>
    overmarkUsageStorage(context, storage)
        .markShown(overmarkUsageKey(featureId));
