import 'package:flutter/widgets.dart';

/// Keys on the default card's parts, so widget tests can find and tap them.
///
/// ```dart
/// await tester.tap(find.byKey(OvermarkKeys.next));
/// await tester.pumpAndSettle();
/// ```
///
/// A custom [OvermarkStep.cardBuilder] card does not carry these keys unless
/// you add them yourself.
abstract final class OvermarkKeys {
  /// The default explanation card.
  static const Key card = ValueKey<String>('overmark.card');

  /// The advance button (Next, or Done on the last step).
  static const Key next = ValueKey<String>('overmark.next');

  /// The back button.
  static const Key previous = ValueKey<String>('overmark.previous');

  /// The skip button, on the card or on the scrim while a step loads.
  static const Key skip = ValueKey<String>('overmark.skip');

  /// The hand shown on an action step when `OvermarkTheme.tapHint` is on.
  static const Key tapHint = ValueKey<String>('overmark.tapHint');
}
