import 'package:flutter/material.dart';

/// Text shown on the default card's controls.
///
/// Override these to translate the tour.
@immutable
class OvermarkLabels {
  /// Creates the label set used by the default card.
  const OvermarkLabels({
    this.next = 'Next',
    this.skip = 'Skip',
    this.done = 'Got it',
  });

  /// Label of the advance button on every step but the last.
  final String next;

  /// Label of the button that ends the tour early.
  final String skip;

  /// Label of the advance button on the last step.
  final String done;

  /// Returns a copy with the given fields replaced.
  OvermarkLabels copyWith({String? next, String? skip, String? done}) {
    return OvermarkLabels(
      next: next ?? this.next,
      skip: skip ?? this.skip,
      done: done ?? this.done,
    );
  }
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

  /// Returns a copy with the given fields replaced.
  OvermarkTheme copyWith({
    Color? scrimColor,
    Color? spotlightBorderColor,
    double? spotlightBorderWidth,
    double? spotlightRadius,
    EdgeInsets? spotlightPadding,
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
  }) {
    return OvermarkTheme(
      scrimColor: scrimColor ?? this.scrimColor,
      spotlightBorderColor: spotlightBorderColor ?? this.spotlightBorderColor,
      spotlightBorderWidth: spotlightBorderWidth ?? this.spotlightBorderWidth,
      spotlightRadius: spotlightRadius ?? this.spotlightRadius,
      spotlightPadding: spotlightPadding ?? this.spotlightPadding,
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

    return copyWith(
      scrimColor: scrimColor ?? colors.scrim.withAlpha(158),
      spotlightBorderColor:
          spotlightBorderColor ?? const Color(0xFFFFFFFF).withAlpha(217),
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
    );
  }
}
