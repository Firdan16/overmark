/// How a tour ended.
enum OvermarkOutcome {
  /// The user reached the end of the tour.
  completed,

  /// The user ended the tour early through the skip control.
  skipped,

  /// The tour was closed by the system back gesture or button.
  dismissed,

  /// The tour never ran, because it had already been shown or because none of
  /// its anchors were on screen.
  notShown,
}
