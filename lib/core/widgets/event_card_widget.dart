import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:zynkup/core/theme/app_theme.dart';
import 'package:zynkup/features/events/models/event_model.dart';
import 'package:cached_network_image/cached_network_image.dart';

class EventCardWidget extends StatefulWidget {
  const EventCardWidget({
    super.key,
    required this.event,
    required this.onTap,
    this.compact = false,
  });

  final Event event;
  final VoidCallback onTap;
  final bool compact;

  @override
  State<EventCardWidget> createState() => _EventCardWidgetState();
}

class _EventCardWidgetState extends State<EventCardWidget> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final category = widget.event.category.name;
    final joined = widget.event.attendeeCount > 0
        ? widget.event.attendeeCount
        : widget.event.registeredUsers.length;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        scale: _hovering ? 1.025 : 1.0,
        curve: Curves.easeOutCubic,
        child: GestureDetector(
          onTap: widget.onTap,
          child: ClipRRect(
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(ZynkRadius.xl),
              border: Border.all(
                color: _hovering ? ZynkColors.primary.withValues(alpha: 0.5) : ZynkColors.darkBorder,
                width: 1,
              ),
              boxShadow: _hovering ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ] : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(ZynkRadius.xl - 1),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Banner(event: widget.event, compact: widget.compact),
              Padding(
                padding: EdgeInsets.all(ZynkLayout.isCompact(context) ? 12 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              CategoryBadge(category),
                              if (widget.event.isInterCollege)
                                _InterCollegePill(event: widget.event),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('MMM d').format(widget.event.date),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          color: ZynkColors.warmBrown.withValues(alpha: 0.7),
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.event.venue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: ZynkColors.darkMuted.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Fixed height so cards with attendees (24px avatars) and
                    // without ("Be the first to join") line up in a grid.
                    SizedBox(
                      height: 24,
                      child: Row(
                      children: [
                        // Dynamic Avatar Stack for energy
                        if (joined > 0)
                          SizedBox(
                            width: 32 + (math.min(joined - 1, 2) * 12).toDouble(),
                            height: 24,
                            child: Stack(
                              children: List.generate(
                                math.min(joined, 3),
                                (index) => Positioned(
                                  left: index * 12.0,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Theme.of(context).colorScheme.surface,
                                        width: 1.5,
                                      ),
                                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                    ),
                                    child: ClipOval(
                                      child: CachedNetworkImage(imageUrl: 'https://api.dicebear.com/7.x/avataaars/png?seed=${widget.event.id}_$index',
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) =>  Icon(
                                          Icons.person,
                                          size: 14,
                                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: ZynkColors.gold,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: ZynkColors.gold.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        if (joined > 0) const SizedBox(width: 8),
                        Text(
                          joined > 0 
                              ? '+$joined going'
                              : 'Be the first to join',
                          style: TextStyle(
                            color: joined > 0 ? ZynkColors.gold : ZynkColors.darkMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
),
);
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.event, required this.compact});

  final Event event;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // Slightly shorter banner on phones so more of the card fits on screen.
    final height = compact ? 86.0 : (ZynkLayout.isCompact(context) ? 120.0 : 136.0);
    final image = event.imageUrls.isNotEmpty ? event.imageUrls.first : null;
    if (image == null || image.isEmpty) {
      return _GradientBanner(event: event, height: height);
    }
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      child: Stack(
        children: [
          Hero(
            tag: 'event_image_${event.id}',
            child: CachedNetworkImage(imageUrl: image,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) =>
                  _GradientBanner(event: event, height: height),
            ),
          ),
          // Bottom fade for text readability
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: height * 0.5,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Theme.of(context).colorScheme.surface.withValues(alpha: 0.6),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientBanner extends StatelessWidget {
  const _GradientBanner({required this.event, required this.height});

  final Event event;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: ZynkGradients.forCategory(event.category.name),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Stack(
        children: [
          // Subtle pattern overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Icon(
                Icons.local_activity_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InterCollegePill extends StatelessWidget {
  final Event event;
  const _InterCollegePill({required this.event});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isVs = event.matchupType == 'vs';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? (isVs ? const Color(0xFF3B1E1E) : const Color(0xFF1E2D3B))
            : (isVs ? const Color(0xFFFEE2E2) : const Color(0xFFE0F2FE)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? (isVs
                  ? const Color(0xFFEF4444).withValues(alpha: 0.4)
                  : const Color(0xFF38BDF8).withValues(alpha: 0.4))
              : (isVs ? const Color(0xFFFCA5A5) : const Color(0xFFBAE6FD)),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isVs ? '⚔️' : '🤝',
            style: const TextStyle(fontSize: 11),
          ),
          const SizedBox(width: 4),
          Text(
            event.shortMatchupLabel.replaceFirst(RegExp(r'^(⚔️|🤝)\s*'), ''),
            style: TextStyle(
              color: isDark
                  ? (isVs ? const Color(0xFFFCA5A5) : const Color(0xFF7DD3FC))
                  : (isVs ? const Color(0xFFB91C1C) : const Color(0xFF0369A1)),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

