import 'dart:ui';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/still_colors.dart';
import '../theme/still_motion.dart';

/// Shared metrics so tab bodies clear the floating glass bar consistently.
abstract final class GlassNavMetrics {
  static const double barHeight = 64;
  static const double contentGap = 28;

  /// Bottom padding for scroll content under [GlassNavBar] (`extendBody: true`).
  static double contentBottomInset(BuildContext context) {
    return MediaQuery.paddingOf(context).bottom + barHeight + contentGap;
  }

  /// Extra margin so floating SnackBars sit above the glass bar.
  static EdgeInsets snackBarMargin(BuildContext context) {
    return EdgeInsets.fromLTRB(
      16,
      0,
      16,
      contentBottomInset(context) - contentGap + 12,
    );
  }
}

class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    required this.selectedIndex,
    required this.dark,
    required this.logKey,
    required this.youKey,
    required this.onDestinationSelected,
    super.key,
  });

  final int selectedIndex;
  final bool dark;
  final GlobalKey logKey;
  final GlobalKey youKey;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double bottom = MediaQuery.paddingOf(context).bottom;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (dark ? const Color(0xFF0C0D10) : StillColors.paper)
                .withAlpha(dark ? 185 : 170),
            border: Border(
              top: BorderSide(
                color: colors.onSurface.withAlpha(dark ? 28 : 16),
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: SizedBox(
              height: 64,
              child: Row(
                children: <Widget>[
                  NavItem(
                    selected: selectedIndex == 0,
                    icon: Icons.circle_outlined,
                    selectedIcon: Icons.circle,
                    label: 'Focus',
                    onTap: () => onDestinationSelected(0),
                  ),
                  NavItem(
                    tourKey: logKey,
                    selected: selectedIndex == 1,
                    icon: Icons.list_alt_outlined,
                    selectedIcon: Icons.list_alt,
                    label: 'Sessions',
                    onTap: () => onDestinationSelected(1),
                  ),
                  NavItem(
                    tourKey: youKey,
                    selected: selectedIndex == 2,
                    icon: Icons.person_outline,
                    selectedIcon: Icons.person,
                    label: 'You',
                    onTap: () => onDestinationSelected(2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NavItem extends StatefulWidget {
  const NavItem({
    super.key,
    required this.selected,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.onTap,
    this.tourKey,
  });

  final bool selected;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final VoidCallback onTap;

  /// Tight hit target for Overmark (icon + label), not the full Expanded slot.
  final Key? tourKey;

  @override
  State<NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<NavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color color =
        widget.selected ? colors.onSurface : colors.onSurface.withAlpha(120);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: pressScaleDuration(_pressed, outMs: 150),
          curve: easeOut,
          child: Column(
            key: widget.tourKey,
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                switchInCurve: easeOut,
                transitionBuilder: (Widget child, Animation<double> anim) {
                  return FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.88, end: 1).animate(anim),
                      child: child,
                    ),
                  );
                },
                child: Icon(
                  widget.selected ? widget.selectedIcon : widget.icon,
                  key: ValueKey<bool>(widget.selected),
                  size: 22,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: -0.1,
                  fontWeight:
                      widget.selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
