// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/still_motion.dart';

class OutcomeBadge extends StatelessWidget {
  const OutcomeBadge({
    required this.outcome,
    required this.reduceMotion,
    super.key,
  });

  final String outcome;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedSwitcher(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      switchInCurve: easeOut,
      transitionBuilder: (Widget child, Animation<double> anim) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(anim),
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey<String>(outcome),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.onSurface.withAlpha(dark ? 22 : 12),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          outcome,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colors.onSurface.withAlpha(140),
            fontFeatures: const <FontFeature>[
              FontFeature.tabularFigures(),
            ],
          ),
        ),
      ),
    );
  }
}

class LabSection extends StatelessWidget {
  const LabSection({
    required this.label,
    required this.children,
    super.key,
  });

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.85,
            color: colors.onSurface.withAlpha(120),
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            const double gap = 8;
            final int columns = children.length.clamp(1, 3);
            final double width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: <Widget>[
                for (final Widget child in children)
                  SizedBox(width: width, child: child),
              ],
            );
          },
        ),
      ],
    );
  }
}

class LabTile extends StatefulWidget {
  const LabTile({
    required this.label,
    required this.hint,
    required this.onTap,
    this.emphasized = false,
    super.key,
  });

  final String label;
  final String hint;
  final VoidCallback onTap;
  final bool emphasized;

  @override
  State<LabTile> createState() => _LabTileState();
}

class _LabTileState extends State<LabTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    final Color fill = widget.emphasized
        ? colors.primary.withAlpha(dark ? 42 : 22)
        : colors.onSurface.withAlpha(dark ? 16 : 8);
    final Color border = widget.emphasized
        ? colors.primary.withAlpha(100)
        : colors.onSurface.withAlpha(dark ? 28 : 12);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: reduceMotion
            ? Duration.zero
            : pressScaleDuration(_pressed, outMs: 150),
        curve: _pressed ? Curves.easeOut : easeOut,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
          curve: easeOut,
          padding: const EdgeInsets.fromLTRB(10, 11, 10, 10),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.15,
                  height: 1.2,
                  color: widget.emphasized
                      ? colors.primary
                      : colors.onSurface.withAlpha(220),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.hint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                  color: colors.onSurface.withAlpha(120),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
