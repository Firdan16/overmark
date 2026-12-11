import 'package:flutter/material.dart';

import 'overmark_announcement.dart';
import 'overmark_announcement_config.dart';
import 'widgets/overmark_announcement_sheet.dart';

/// Internal route used to present an informational announcement.
class OvermarkAnnouncementRoute
    extends PopupRoute<OvermarkAnnouncementOutcome> {
  /// Creates an announcement route.
  OvermarkAnnouncementRoute({
    required this.announcement,
    required this.config,
    super.settings,
  });

  /// Announcement content.
  final OvermarkAnnouncement announcement;

  /// Announcement presentation configuration.
  final OvermarkAnnouncementConfig config;

  @override
  Color? get barrierColor => Colors.black54;

  @override
  bool get barrierDismissible => config.dismissible;

  @override
  String? get barrierLabel => 'Dismiss ${announcement.title}';

  @override
  Duration get transitionDuration => config.animationDuration;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return PopScope(
      canPop: config.dismissible,
      child: GestureDetector(
        onVerticalDragEnd: config.dismissible
            ? (details) {
                if ((details.primaryVelocity ?? 0) > 250) {
                  navigator?.pop(OvermarkAnnouncementOutcome.dismissed);
                }
              }
            : null,
        child: OvermarkAnnouncementSheet(
          announcement: announcement,
          config: config,
          onComplete: () {
            if (isActive) {
              navigator?.pop(OvermarkAnnouncementOutcome.completed);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: config.animationCurve,
      reverseCurve: config.animationCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
