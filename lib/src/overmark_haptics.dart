import 'package:flutter/services.dart';

import 'overmark_config.dart';

/// Fires optional haptic feedback for tour navigation.
void overmarkHaptic(OvermarkHaptics haptics) {
  switch (haptics) {
    case OvermarkHaptics.off:
      return;
    case OvermarkHaptics.selection:
      HapticFeedback.selectionClick();
    case OvermarkHaptics.light:
      HapticFeedback.lightImpact();
  }
}
