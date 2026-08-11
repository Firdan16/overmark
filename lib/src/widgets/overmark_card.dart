import 'package:flutter/material.dart';

import '../overmark_config.dart';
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
    final showPrevious = config.showPrevious && !details.isFirst;
    final showNext = !details.isAwaitingAction;

    return Material(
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
            if (step.title != null)
              Text(step.title!, style: theme.titleStyle),
            if (step.title != null && step.message != null)
              const SizedBox(height: 8),
            if (step.message != null)
              Text(step.message!, style: theme.messageStyle),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                if (showPrevious)
                  InkWell(
                    onTap: details.previous,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(labels.previous, style: theme.skipStyle),
                    ),
                  ),
                if (showSkip)
                  InkWell(
                    onTap: details.skip,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(labels.skip, style: theme.skipStyle),
                    ),
                  ),
                const Spacer(),
                if (config.showIndicator) ...<Widget>[
                  for (int i = 0; i < details.stepCount; i++)
                    Container(
                      width: theme.indicatorSize,
                      height: theme.indicatorSize,
                      margin: EdgeInsets.only(right: theme.indicatorSpacing),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == details.index
                            ? theme.indicatorActiveColor
                            : theme.indicatorColor,
                      ),
                    ),
                  if (showNext) const SizedBox(width: 12),
                ],
                if (showNext)
                  Material(
                    color: theme.buttonColor,
                    borderRadius: BorderRadius.circular(theme.buttonRadius),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(theme.buttonRadius),
                      onTap: details.next,
                      child: Padding(
                        padding: theme.buttonPadding,
                        child: Text(
                          details.isLast ? labels.done : labels.next,
                          style: theme.buttonLabelStyle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
