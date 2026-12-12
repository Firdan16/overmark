import '../flutter_material.dart';

import '../overmark_config.dart';
import '../overmark_keys.dart';
import '../overmark_step.dart';
import '../overmark_theme.dart';

/// The explanation card shown next to the spotlight.
///
/// Replace it per step with [OvermarkStep.cardBuilder] when you need a
/// different layout; restyle it with [OvermarkTheme] when you only need
/// different colours, spacing, or text styles.
class OvermarkCard extends StatelessWidget {
  /// Creates the default card.
  ///
  /// [theme] must already be resolved through [OvermarkTheme.resolve].
  const OvermarkCard({
    required this.details,
    required this.theme,
    required this.labels,
    required this.config,
    super.key,
  });

  /// State of the tour, including the navigation callbacks.
  final OvermarkStepDetails details;

  /// Resolved visual configuration.
  final OvermarkTheme theme;

  /// Text for the card's controls.
  final OvermarkLabels labels;

  /// Behavioural options for the tour.
  final OvermarkConfig config;

  @override
  Widget build(BuildContext context) {
    final step = details.step;
    final showSkip = config.showSkip && !details.isLast;
    final showPrevious =
        config.showPrevious && !details.isFirst && details.canGoBack;
    final showNext = !details.isAwaitingAction;

    final announcement = <String>[
      labels.progress(details.index, details.stepCount),
      if (step.title != null) step.title!,
      if (step.message != null) step.message!,
    ].join('. ');

    return Material(
      key: OvermarkKeys.card,
      color: Colors.transparent,
      child: Container(
        padding: theme.cardPadding,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(theme.cardRadius),
          boxShadow: theme.cardShadows,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // One live-region node that reads "Step 2 of 5. Title. Message."
            // whenever a step appears, instead of three separate nodes the
            // screen reader may or may not announce.
            Semantics(
              container: true,
              liveRegion: true,
              label: announcement,
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (step.title != null)
                      Text(step.title!, style: theme.titleStyle),
                    if (step.title != null && step.message != null)
                      const SizedBox(height: 8),
                    if (step.message != null)
                      Text(step.message!, style: theme.messageStyle),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // OverflowBar instead of Row: at large text sizes the controls
            // stack (Next stays at the end) rather than overflowing the card.
            SizedBox(
              width: double.infinity,
              child: OverflowBar(
                alignment: showPrevious || showSkip
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 12,
                overflowSpacing: 8,
                children: <Widget>[
                  if (showPrevious || showSkip)
                    Wrap(
                      children: <Widget>[
                        if (showPrevious)
                          _TextControl(
                            key: OvermarkKeys.previous,
                            label: labels.previous,
                            style: theme.skipStyle,
                            onTap: details.previous,
                          ),
                        if (showSkip)
                          _TextControl(
                            key: OvermarkKeys.skip,
                            label: labels.skip,
                            style: theme.skipStyle,
                            onTap: details.skip,
                          ),
                      ],
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (config.showIndicator) ...<Widget>[
                        // The progress is already read out with the step.
                        ExcludeSemantics(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              for (int i = 0; i < details.stepCount; i++)
                                Container(
                                  width: theme.indicatorSize,
                                  height: theme.indicatorSize,
                                  margin: EdgeInsets.only(
                                    right: theme.indicatorSpacing,
                                  ),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i == details.index
                                        ? theme.indicatorActiveColor
                                        : theme.indicatorColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (showNext) const SizedBox(width: 12),
                      ],
                      if (showNext)
                        Semantics(
                          button: true,
                          child: Material(
                            key: OvermarkKeys.next,
                            color: theme.buttonColor,
                            borderRadius:
                                BorderRadius.circular(theme.buttonRadius),
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(theme.buttonRadius),
                              onTap: details.next,
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(minHeight: 40),
                                child: Padding(
                                  padding: theme.buttonPadding,
                                  child: Text(
                                    details.isLast ? labels.done : labels.next,
                                    style: theme.buttonLabelStyle,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A quiet text control (Back, Skip) exposed to screen readers as a button.
class _TextControl extends StatelessWidget {
  const _TextControl({
    required this.label,
    required this.style,
    required this.onTap,
    super.key,
  });

  final String label;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(label, style: style),
            ),
          ),
        ),
      ),
    );
  }
}
