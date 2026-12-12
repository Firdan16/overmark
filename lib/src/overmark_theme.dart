import 'flutter_material.dart';

/// Text shown on the default card's controls.
///
/// Override these to translate the tour.
@immutable
class OvermarkLabels {
  /// Creates the label set used by the default card.
  const OvermarkLabels({
    this.next = 'Next',
    this.previous = 'Back',
    this.skip = 'Skip',
    this.done = 'Got it',
    this.tour = 'Guided tour',
    this.stepProgress = 'Step {current} of {total}',
    this.beacon = 'New: {title}',
    this.checklistProgress = '{done} of {total} done',
    this.launcherTitle = 'Guides',
    this.seen = 'Seen',
    this.whatsNewTitle = "What's new",
    this.whatsNewEyebrow = 'Version {version}',
    this.whatsNewTour = 'Show me',
  });

  /// Label of the advance button on every step but the last.
  final String next;

  /// Label of the back button on every step but the first.
  final String previous;

  /// Label of the button that ends the tour early.
  final String skip;

  /// Label of the advance button on the last step.
  final String done;

  /// Name screen readers announce for the tour as a whole.
  final String tour;

  /// Progress read by screen readers when a step appears.
  ///
  /// `{current}` is replaced with the one-based step number and `{total}`
  /// with the number of steps, so translations can reorder them.
  final String stepProgress;

  /// What screen readers say for an `OvermarkBeacon`; `{title}` is replaced
  /// with the beacon's title.
  final String beacon;

  /// Progress line of an `OvermarkChecklist`; `{done}` and `{total}` are
  /// replaced with counts.
  final String checklistProgress;

  /// Heading of the sheet `Overmark.showLauncher` opens.
  final String launcherTitle;

  /// Badge on a launcher entry whose tour has been seen.
  final String seen;

  /// Headline of the `Overmark.showWhatsNew` sheet when the release has no
  /// title of its own.
  final String whatsNewTitle;

  /// Small line above the What's New headline; `{version}` is replaced with
  /// the newest version shown.
  final String whatsNewEyebrow;

  /// Label of the What's New button when a release comes with a tour; the
  /// tour starts when it is pressed.
  final String whatsNewTour;

  /// Resolves [whatsNewEyebrow] for [version].
  String whatsNewVersion(String version) =>
      whatsNewEyebrow.replaceAll('{version}', version);

  /// Resolves [beacon] for a beacon titled [title].
  String beaconLabel(String title) => beacon.replaceAll('{title}', title);

  /// Resolves [checklistProgress] for [done] of [total] items.
  String checklist(int done, int total) {
    return checklistProgress
        .replaceAll('{done}', '$done')
        .replaceAll('{total}', '$total');
  }

  /// Resolves [stepProgress] for the zero-based [index] of [count] steps.
  String progress(int index, int count) {
    return stepProgress
        .replaceAll('{current}', '${index + 1}')
        .replaceAll('{total}', '$count');
  }

  /// Returns a copy with the given fields replaced.
  OvermarkLabels copyWith({
    String? next,
    String? previous,
    String? skip,
    String? done,
    String? tour,
    String? stepProgress,
    String? beacon,
    String? checklistProgress,
    String? launcherTitle,
    String? seen,
    String? whatsNewTitle,
    String? whatsNewEyebrow,
    String? whatsNewTour,
  }) {
    return OvermarkLabels(
      next: next ?? this.next,
      previous: previous ?? this.previous,
      skip: skip ?? this.skip,
      done: done ?? this.done,
      tour: tour ?? this.tour,
      stepProgress: stepProgress ?? this.stepProgress,
      beacon: beacon ?? this.beacon,
      checklistProgress: checklistProgress ?? this.checklistProgress,
      launcherTitle: launcherTitle ?? this.launcherTitle,
      seen: seen ?? this.seen,
      whatsNewTitle: whatsNewTitle ?? this.whatsNewTitle,
      whatsNewEyebrow: whatsNewEyebrow ?? this.whatsNewEyebrow,
      whatsNewTour: whatsNewTour ?? this.whatsNewTour,
    );
  }
}

/// How the explanation card appears when the step changes (Pop-in).
enum OvermarkCardMotion {
  /// Instant swap (default — preserves prior feel).
  none,

  /// Opacity only.
  fade,

  /// Opacity + slight translate.
  fadeSlide,

  /// Opacity + scale from [OvermarkTheme.cardMotionScaleBegin] (never 0).
  fadeScale,
}

/// Visual configuration for the spotlight and the default card.
///
/// Every colour and text style is nullable: leave it null and it is derived
/// from the ambient [Theme], which keeps the tour neutral and at home in both
/// light and dark apps. Use [copyWith] to change only what you need.
@immutable
class OvermarkTheme {
  /// Creates a theme. Null fields fall back to the ambient [Theme].
  const OvermarkTheme({
    this.scrimColor,
    this.spotlightBorderColor,
    this.spotlightBorderWidth = 2,
    this.spotlightRadius = 18,
    this.spotlightPadding = const EdgeInsets.all(8),
    this.spotlightRimBlur = 0,
    this.spotlightRimColor,
    this.spotlightGlowBlur = 0,
    this.spotlightGlowColor,
    this.spotlightPulse = false,
    this.spotlightPulseAmplitude = 0.03,
    this.spotlightPulseDuration = const Duration(milliseconds: 1800),
    this.secondaryHoleStrength = 0.4,
    this.cardMotion = OvermarkCardMotion.none,
    this.cardMotionOffset = const Offset(0, 8),
    this.cardMotionScaleBegin = 0.96,
    this.cardColor,
    this.cardRadius = 20,
    this.cardPadding = const EdgeInsets.all(16),
    this.cardMargin = const EdgeInsets.symmetric(horizontal: 24),
    this.cardGap = 16,
    this.cardShadows,
    this.titleStyle,
    this.messageStyle,
    this.skipStyle,
    this.buttonLabelStyle,
    this.buttonColor,
    this.buttonPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 8,
    ),
    this.buttonRadius = 99,
    this.indicatorSize = 6,
    this.indicatorSpacing = 4,
    this.indicatorColor,
    this.indicatorActiveColor,
    this.showLeaderLine = true,
    this.leaderLineColor,
    this.leaderLineWidth = 1.5,
    this.tapHint = false,
    this.tapHintColor,
    this.tapHintSize = 36,
  });

  /// Colour of the dimmed area outside the spotlight.
  ///
  /// Defaults to [ColorScheme.scrim] at 62% opacity.
  final Color? scrimColor;

  /// Colour of the ring drawn around the spotlight.
  ///
  /// Defaults to white at 85% opacity, which reads well against the scrim in
  /// both light and dark apps.
  final Color? spotlightBorderColor;

  /// Thickness of the ring around the spotlight. Set to 0 to hide it.
  final double spotlightBorderWidth;

  /// Corner radius of a [OvermarkShape.rrect] spotlight.
  final double spotlightRadius;

  /// How far the spotlight extends beyond the highlighted widget.
  final EdgeInsets spotlightPadding;

  /// Soft rim blur around the cut-out edge. `0` keeps a hard cutout.
  final double spotlightRimBlur;

  /// Colour of the soft rim. Defaults from [spotlightBorderColor].
  final Color? spotlightRimColor;

  /// Outer glow blur. `0` disables glow.
  final double spotlightGlowBlur;

  /// Colour of the outer glow.
  final Color? spotlightGlowColor;

  /// Whether the hole gently breathes (pulse). Off by default.
  final bool spotlightPulse;

  /// Pulse scale amplitude (≤ ~0.03 recommended).
  final double spotlightPulseAmplitude;

  /// Period of one pulse cycle.
  final Duration spotlightPulseDuration;

  /// How open secondary holes are (`0` invisible, `1` full cutout).
  final double secondaryHoleStrength;

  /// Card appear motion when the step changes.
  final OvermarkCardMotion cardMotion;

  /// Slide distance for [OvermarkCardMotion.fadeSlide].
  final Offset cardMotionOffset;

  /// Starting scale for [OvermarkCardMotion.fadeScale] (never use 0).
  final double cardMotionScaleBegin;

  /// Background colour of the default card. Defaults to [ColorScheme.surface].
  final Color? cardColor;

  /// Corner radius of the default card.
  final double cardRadius;

  /// Inner padding of the default card.
  final EdgeInsets cardPadding;

  /// Gap between the card and the edges of the screen.
  final EdgeInsets cardMargin;

  /// Gap between the spotlight and the card.
  final double cardGap;

  /// Shadows cast by the default card.
  ///
  /// Defaults to a single soft shadow built from [ColorScheme.shadow].
  final List<BoxShadow>? cardShadows;

  /// Style of [OvermarkStep.title]. Defaults to an 18px bold title.
  final TextStyle? titleStyle;

  /// Style of [OvermarkStep.message]. Defaults to 14px body copy.
  final TextStyle? messageStyle;

  /// Style of the skip label. Defaults to a muted 14px label.
  final TextStyle? skipStyle;

  /// Style of the advance button's label.
  final TextStyle? buttonLabelStyle;

  /// Fill colour of the advance button. Defaults to [ColorScheme.primary].
  final Color? buttonColor;

  /// Inner padding of the advance button.
  final EdgeInsets buttonPadding;

  /// Corner radius of the advance button.
  final double buttonRadius;

  /// Diameter of a progress dot.
  final double indicatorSize;

  /// Gap between progress dots.
  final double indicatorSpacing;

  /// Colour of inactive progress dots.
  final Color? indicatorColor;

  /// Colour of the progress dot for the current step.
  final Color? indicatorActiveColor;

  /// Whether a leader line is drawn between the card and the spotlight.
  final bool showLeaderLine;

  /// Colour of the leader line. Defaults to [spotlightBorderColor].
  final Color? leaderLineColor;

  /// Thickness of the leader line.
  final double leaderLineWidth;

  /// Whether an action step shows a hand tapping the hole, so it is clear
  /// that the real control should be pressed. Off by default.
  ///
  /// The hand taps on a loop until the step is done and holds still when the
  /// system asks for reduced motion. While it loops `pumpAndSettle` cannot
  /// settle, so widget tests that turn it on should disable animations.
  final bool tapHint;

  /// Colour of the [tapHint] hand. Defaults to white, like the spotlight
  /// ring.
  final Color? tapHintColor;

  /// Size of the [tapHint] hand.
  final double tapHintSize;

  /// Returns a copy with the given fields replaced.
  OvermarkTheme copyWith({
    Color? scrimColor,
    Color? spotlightBorderColor,
    double? spotlightBorderWidth,
    double? spotlightRadius,
    EdgeInsets? spotlightPadding,
    double? spotlightRimBlur,
    Color? spotlightRimColor,
    double? spotlightGlowBlur,
    Color? spotlightGlowColor,
    bool? spotlightPulse,
    double? spotlightPulseAmplitude,
    Duration? spotlightPulseDuration,
    double? secondaryHoleStrength,
    OvermarkCardMotion? cardMotion,
    Offset? cardMotionOffset,
    double? cardMotionScaleBegin,
    Color? cardColor,
    double? cardRadius,
    EdgeInsets? cardPadding,
    EdgeInsets? cardMargin,
    double? cardGap,
    List<BoxShadow>? cardShadows,
    TextStyle? titleStyle,
    TextStyle? messageStyle,
    TextStyle? skipStyle,
    TextStyle? buttonLabelStyle,
    Color? buttonColor,
    EdgeInsets? buttonPadding,
    double? buttonRadius,
    double? indicatorSize,
    double? indicatorSpacing,
    Color? indicatorColor,
    Color? indicatorActiveColor,
    bool? showLeaderLine,
    Color? leaderLineColor,
    double? leaderLineWidth,
    bool? tapHint,
    Color? tapHintColor,
    double? tapHintSize,
  }) {
    return OvermarkTheme(
      scrimColor: scrimColor ?? this.scrimColor,
      spotlightBorderColor: spotlightBorderColor ?? this.spotlightBorderColor,
      spotlightBorderWidth: spotlightBorderWidth ?? this.spotlightBorderWidth,
      spotlightRadius: spotlightRadius ?? this.spotlightRadius,
      spotlightPadding: spotlightPadding ?? this.spotlightPadding,
      spotlightRimBlur: spotlightRimBlur ?? this.spotlightRimBlur,
      spotlightRimColor: spotlightRimColor ?? this.spotlightRimColor,
      spotlightGlowBlur: spotlightGlowBlur ?? this.spotlightGlowBlur,
      spotlightGlowColor: spotlightGlowColor ?? this.spotlightGlowColor,
      spotlightPulse: spotlightPulse ?? this.spotlightPulse,
      spotlightPulseAmplitude:
          spotlightPulseAmplitude ?? this.spotlightPulseAmplitude,
      spotlightPulseDuration:
          spotlightPulseDuration ?? this.spotlightPulseDuration,
      secondaryHoleStrength:
          secondaryHoleStrength ?? this.secondaryHoleStrength,
      cardMotion: cardMotion ?? this.cardMotion,
      cardMotionOffset: cardMotionOffset ?? this.cardMotionOffset,
      cardMotionScaleBegin: cardMotionScaleBegin ?? this.cardMotionScaleBegin,
      cardColor: cardColor ?? this.cardColor,
      cardRadius: cardRadius ?? this.cardRadius,
      cardPadding: cardPadding ?? this.cardPadding,
      cardMargin: cardMargin ?? this.cardMargin,
      cardGap: cardGap ?? this.cardGap,
      cardShadows: cardShadows ?? this.cardShadows,
      titleStyle: titleStyle ?? this.titleStyle,
      messageStyle: messageStyle ?? this.messageStyle,
      skipStyle: skipStyle ?? this.skipStyle,
      buttonLabelStyle: buttonLabelStyle ?? this.buttonLabelStyle,
      buttonColor: buttonColor ?? this.buttonColor,
      buttonPadding: buttonPadding ?? this.buttonPadding,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      indicatorSize: indicatorSize ?? this.indicatorSize,
      indicatorSpacing: indicatorSpacing ?? this.indicatorSpacing,
      indicatorColor: indicatorColor ?? this.indicatorColor,
      indicatorActiveColor: indicatorActiveColor ?? this.indicatorActiveColor,
      showLeaderLine: showLeaderLine ?? this.showLeaderLine,
      leaderLineColor: leaderLineColor ?? this.leaderLineColor,
      leaderLineWidth: leaderLineWidth ?? this.leaderLineWidth,
      tapHint: tapHint ?? this.tapHint,
      tapHintColor: tapHintColor ?? this.tapHintColor,
      tapHintSize: tapHintSize ?? this.tapHintSize,
    );
  }

  /// Fills every null field from the ambient [Theme] of [context].
  ///
  /// The tour resolves its theme once per build, so widgets downstream can rely
  /// on the returned instance having no null colours or text styles.
  OvermarkTheme resolve(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final border = spotlightBorderColor ?? Colors.white.withAlpha(217);

    return copyWith(
      scrimColor: scrimColor ?? colors.scrim.withAlpha(158),
      spotlightBorderColor: border,
      spotlightRimColor: spotlightRimColor ?? border.withAlpha(90),
      spotlightGlowColor: spotlightGlowColor ?? border.withAlpha(50),
      cardColor: cardColor ?? colors.surface,
      cardShadows: cardShadows ??
          <BoxShadow>[
            BoxShadow(
              color: colors.shadow.withAlpha(64),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
      titleStyle: titleStyle ??
          (text.titleMedium ?? const TextStyle()).copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: colors.onSurface,
          ),
      messageStyle: messageStyle ??
          (text.bodyMedium ?? const TextStyle()).copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.45,
            color: colors.onSurfaceVariant,
          ),
      skipStyle: skipStyle ??
          (text.labelLarge ?? const TextStyle()).copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            height: 1.2,
            color: colors.onSurfaceVariant.withAlpha(166),
          ),
      buttonLabelStyle: buttonLabelStyle ??
          (text.labelLarge ?? const TextStyle()).copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            height: 1.2,
            color: colors.onPrimary,
          ),
      buttonColor: buttonColor ?? colors.primary,
      indicatorColor: indicatorColor ?? colors.outlineVariant,
      indicatorActiveColor: indicatorActiveColor ?? colors.primary,
      leaderLineColor: leaderLineColor ?? border,
      tapHintColor: tapHintColor ?? Colors.white,
    );
  }
}
