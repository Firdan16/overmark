// Overmark builds on the framework's Material library so it keeps running on
// Flutter 3.27. Flutter 3.47 moved Material into `package:material_ui` and
// deprecated this import; Overmark 1.0 makes that move. Until then every file
// in the package imports Material through this one file, so the deprecation is
// acknowledged in a single place.
// ignore: deprecated_member_use
export 'package:flutter/material.dart';
