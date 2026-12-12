import '../flutter_material.dart';

import '../overmark_announcement.dart';
import '../overmark_announcement_config.dart';

/// Internal bottom-sheet content for an informational announcement.
class OvermarkAnnouncementSheet extends StatelessWidget {
  /// Creates announcement sheet content.
  const OvermarkAnnouncementSheet({
    required this.announcement,
    required this.config,
    required this.onComplete,
    super.key,
  });

  /// Announcement content.
  final OvermarkAnnouncement announcement;

  /// Announcement presentation configuration.
  final OvermarkAnnouncementConfig config;

  /// Called when the close action is pressed.
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final bottom = media.viewInsets.bottom + media.padding.bottom;
    final maxHeight = media.size.height * config.maxHeightFactor;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      label: announcement.title,
      explicitChildNodes: true,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Material(
            color: config.backgroundColor ?? theme.colorScheme.surface,
            elevation: config.elevation,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(config.radius),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: config.padding
                  .copyWith(bottom: config.padding.bottom + bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (config.showDragHandle)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color:
                              theme.colorScheme.onSurfaceVariant.withAlpha(110),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  Flexible(
                    child: CustomScrollView(
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      slivers: <Widget>[
                        SliverToBoxAdapter(
                            child: _Header(announcement: announcement)),
                        SliverPadding(
                          padding: const EdgeInsets.only(top: 20),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                if (index.isOdd) {
                                  return config.showItemDividers
                                      ? const Divider(height: 24)
                                      : const SizedBox(height: 12);
                                }
                                return _Item(
                                  item: announcement.items[index ~/ 2],
                                  theme: theme,
                                );
                              },
                              childCount: announcement.items.length * 2 - 1,
                            ),
                          ),
                        ),
                        if (announcement.footer != null)
                          SliverPadding(
                            padding: const EdgeInsets.only(top: 18),
                            sliver: SliverToBoxAdapter(
                              child: Text(
                                announcement.footer!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (config.showCloseButton)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: SizedBox(
                        width: double.infinity,
                        // FilledButton is already one button node labelled
                        // by its text; a Semantics wrapper doubled it.
                        child: FilledButton(
                          onPressed: onComplete,
                          child: Text(config.closeLabel),
                        ),
                      ),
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

class _Header extends StatelessWidget {
  const _Header({required this.announcement});

  final OvermarkAnnouncement announcement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (announcement.eyebrow != null)
          Text(
            announcement.eyebrow!,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            announcement.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (announcement.message.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            announcement.message,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.theme});

  final OvermarkAnnouncementItem item;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colorScheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (item.builder != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              width: 64,
              height: 64,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Builder(
                  builder: (context) {
                    try {
                      return item.builder!(context);
                    } catch (_) {
                      return _Icon(icon: item.icon);
                    }
                  },
                ),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _Icon(icon: item.icon),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      item.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (item.badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        item.badge!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              if (item.category != null) ...<Widget>[
                const SizedBox(height: 3),
                Text(
                  item.category!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                item.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              for (final metadata in item.metadata)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    metadata,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Icon extends StatelessWidget {
  const _Icon({this.icon});

  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon ?? Icons.auto_awesome_outlined,
        color: colors.onPrimaryContainer,
      ),
    );
  }
}
