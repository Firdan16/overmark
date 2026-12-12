// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:overmark/overmark.dart';

/// The version Still pretends to be. A real app reads its own, for example
/// with `package_info_plus`.
const String stillVersion = '1.4.0';

/// Still's release notes, oldest first. home_page shows them with
/// `Overmark.showWhatsNew` at launch: a fresh install sees nothing, an
/// update sees what it missed. [reveal] scrolls the schedule back into view
/// when the tour starts from further down the page.
List<OvermarkRelease> stillReleases(
  GlobalKey scheduleKey, {
  OvermarkStepPrepare? reveal,
}) {
  return <OvermarkRelease>[
    OvermarkRelease(
      version: '1.2.0',
      items: const <OvermarkAnnouncementItem>[
        OvermarkAnnouncementItem(
          id: 'dark',
          title: 'Dark mode',
          description: 'Follows the system, or pick it under You.',
          icon: Icons.dark_mode_outlined,
        ),
      ],
    ),
    OvermarkRelease(
      version: '1.3.0',
      items: const <OvermarkAnnouncementItem>[
        OvermarkAnnouncementItem(
          id: 'history',
          title: 'Session history',
          description: 'Every focus block, on the Sessions tab.',
          icon: Icons.history_rounded,
        ),
      ],
    ),
    OvermarkRelease(
      version: '1.4.0',
      title: 'Plan your day faster',
      message: 'Two small changes to the Focus tab.',
      items: const <OvermarkAnnouncementItem>[
        OvermarkAnnouncementItem(
          id: 'blocks',
          title: 'Load a block in one tap',
          description: 'Tap any block in your schedule to put it on the '
              'timer.',
          icon: Icons.view_agenda_outlined,
          badge: 'New',
        ),
        OvermarkAnnouncementItem(
          id: 'guides',
          title: 'Guides',
          description: 'Replay any tour from the help button at the top.',
          icon: Icons.help_outline_rounded,
        ),
      ],
      tour: <OvermarkStep>[
        OvermarkStep(
          anchorKey: scheduleKey,
          prepare: reveal,
          title: 'Load a block',
          message: 'Tap a block and it moves onto the timer.',
        ),
        const OvermarkStep(
          anchorId: 'guides',
          title: 'Guides',
          message: 'Every tour lives here, any time you want it again.',
        ),
      ],
    ),
  ];
}
