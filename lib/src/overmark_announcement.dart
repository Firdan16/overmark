import 'package:flutter/material.dart';

/// The result of an informational announcement.
enum OvermarkAnnouncementOutcome {
  /// The announcement was closed normally.
  completed,

  /// The announcement was dismissed by back, barrier, or drag.
  dismissed,

  /// The announcement was not shown.
  notShown,
}

/// Immutable content for an informational announcement.
@immutable
class OvermarkAnnouncement {
  /// Creates an announcement.
  OvermarkAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    required List<OvermarkAnnouncementItem> items,
    this.eyebrow,
    this.footer,
  }) : items = List<OvermarkAnnouncementItem>.unmodifiable(items) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be empty');
    }
    if (items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'must not be empty');
    }
    final ids = <String>{};
    for (final item in items) {
      if (!ids.add(item.id)) {
        throw ArgumentError.value(
          item.id,
          'items',
          'item ids must be unique',
        );
      }
    }
  }

  /// Stable id used by once-only storage.
  final String id;

  /// Main announcement heading.
  final String title;

  /// Supporting announcement copy.
  final String message;

  /// Items shown in the announcement.
  final List<OvermarkAnnouncementItem> items;

  /// Optional eyebrow shown above [title].
  final String? eyebrow;

  /// Optional footer copy shown below the items.
  final String? footer;
}

/// One informational item inside an [OvermarkAnnouncement].
@immutable
class OvermarkAnnouncementItem {
  /// Creates an announcement item.
  const OvermarkAnnouncementItem({
    required this.id,
    required this.title,
    required this.description,
    this.category,
    this.badge,
    this.metadata = const <String>[],
    this.icon,
    this.builder,
  }) : assert(id != '', 'id must not be empty'),
       assert(title != '', 'title must not be empty'),
       assert(description != '', 'description must not be empty');

  /// Stable item id.
  final String id;

  /// Item heading.
  final String title;

  /// Item description.
  final String description;

  /// Optional category, such as Android or iOS.
  final String? category;

  /// Optional status badge, such as Ready.
  final String? badge;

  /// Optional short metadata lines.
  final List<String> metadata;

  /// Optional leading icon.
  final IconData? icon;

  /// Optional bounded custom visual.
  final WidgetBuilder? builder;
}
