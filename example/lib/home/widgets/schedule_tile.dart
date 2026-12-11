// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../data/schedule_blocks.dart';
import '../../theme/still_motion.dart';

class ScheduleTile extends StatefulWidget {
  const ScheduleTile({
    required this.block,
    required this.selected,
    required this.dark,
    required this.onTap,
    super.key,
  });

  final Block block;
  final bool selected;
  final bool dark;
  final VoidCallback onTap;

  @override
  State<ScheduleTile> createState() => _ScheduleTileState();
}

class _ScheduleTileState extends State<ScheduleTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool active = widget.selected;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: pressScaleDuration(_pressed),
        curve: easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: easeInOut,
          width: 138,
          padding: const EdgeInsets.fromLTRB(15, 15, 15, 13),
          decoration: BoxDecoration(
            color: active
                ? colors.onSurface
                : (widget.dark
                    ? Colors.white.withAlpha(10)
                    : Colors.white.withAlpha(200)),
            borderRadius: BorderRadius.circular(16),
            border: active
                ? null
                : Border.all(
                    color: colors.onSurface.withAlpha(widget.dark ? 28 : 14),
                  ),
            boxShadow: active
                ? <BoxShadow>[
                    BoxShadow(
                      color: colors.onSurface.withAlpha(55),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : <BoxShadow>[
                    BoxShadow(
                      color: colors.onSurface.withAlpha(widget.dark ? 0 : 10),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                widget.block.time,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                  color: active
                      ? colors.surface.withAlpha(165)
                      : colors.onSurface.withAlpha(125),
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                widget.block.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  letterSpacing: -0.2,
                  color: active ? colors.surface : colors.onSurface,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${widget.block.minutes} min',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: active
                      ? colors.surface.withAlpha(155)
                      : colors.onSurface.withAlpha(115),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
