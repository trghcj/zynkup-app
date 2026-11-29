import 'package:flutter/material.dart';

/// Rebuilds its child with a `hovering` flag and shows a click cursor, so
/// clickable cards can react to the mouse on the web. No effect on touch.
class HoverBuilder extends StatefulWidget {
  const HoverBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool hovering) builder;

  @override
  State<HoverBuilder> createState() => _HoverBuilderState();
}

class _HoverBuilderState extends State<HoverBuilder> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: widget.builder(context, _hovering),
    );
  }
}

/// "Tech · 12 members" instead of a generic placeholder.
String clubSubtitle(Map club) {
  final category = (club['category'] ?? '').toString().trim();
  final members = club['member_count'];
  final parts = <String>[
    if (category.isNotEmpty) category[0].toUpperCase() + category.substring(1),
    if (members is int) '$members member${members == 1 ? '' : 's'}',
  ];
  return parts.isEmpty ? 'Campus Club' : parts.join(' · ');
}

/// First image of an event (the API sends `image_urls`), or null.
String? eventThumbnail(dynamic event) {
  if (event is! Map) return null;
  final cover = event['cover_url'];
  if (cover is String && cover.isNotEmpty) return cover;
  final urls = event['image_urls'];
  if (urls is List && urls.isNotEmpty && urls.first is String && (urls.first as String).isNotEmpty) {
    return urls.first as String;
  }
  return null;
}
