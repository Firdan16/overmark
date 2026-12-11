// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/still_motion.dart';

class IconPress extends StatefulWidget {
  const IconPress({
    required this.onPressed,
    required this.child,
    this.tooltip,
    super.key,
  });

  final VoidCallback onPressed;
  final Widget child;
  final String? tooltip;

  @override
  State<IconPress> createState() => _IconPressState();
}

class _IconPressState extends State<IconPress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Widget button = GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: pressScaleDuration(_pressed, outMs: 150),
        curve: easeOut,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: widget.child,
        ),
      ),
    );

    if (widget.tooltip == null) return button;
    return Tooltip(message: widget.tooltip!, child: button);
  }
}
