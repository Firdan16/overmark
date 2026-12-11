// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:overmark/overmark.dart';

OvermarkAnnouncement buildWidgetAnnouncement() {
  return OvermarkAnnouncement(
    id: 'still-widgets-ready-v1',
    eyebrow: 'New in Still',
    title: 'Widgets are ready',
    message:
        'Keep your focus visible with a quick glance from your home screen.',
    items: const <OvermarkAnnouncementItem>[
      OvermarkAnnouncementItem(
        id: 'android-home-screen',
        title: 'Home screen widget',
        description: 'See your active focus block without opening Still.',
        category: 'Android',
        badge: 'Ready',
        metadata: <String>['Home screen', 'Android'],
        icon: Icons.widgets_outlined,
      ),
      OvermarkAnnouncementItem(
        id: 'ios-widgetkit',
        title: 'WidgetKit widget',
        description: 'Bring your focus to iPhone and Lock Screen.',
        category: 'iOS',
        badge: 'Ready',
        metadata: <String>['WidgetKit', 'iOS'],
        icon: Icons.dashboard_customize_outlined,
      ),
    ],
    footer: 'No setup is required to explore what is available.',
  );
}

class WidgetAnnouncementLauncher extends StatelessWidget {
  const WidgetAnnouncementLauncher({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.primaryContainer.withAlpha(150),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Icon(Icons.auto_awesome_outlined, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Widgets are ready',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Explore Android and iOS widgets',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
