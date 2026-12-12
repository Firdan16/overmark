import 'package:flutter/foundation.dart';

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
