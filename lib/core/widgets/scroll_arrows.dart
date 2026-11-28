import 'package:flutter/material.dart';
import 'package:zynkup/core/theme/app_theme.dart';

/// Wraps a horizontal list with left/right arrow buttons on wide screens.
///
/// On the web a horizontal row that runs past the edge gives mouse users no
/// hint that it scrolls. The arrows appear only when there is more content in
/// that direction. Phones keep plain swipe scrolling with no arrows.
class ScrollArrows extends StatefulWidget {
  const ScrollArrows({super.key, required this.height, required this.builder});

  final double height;

  /// Builds the horizontal scrollable; it must use the given controller.
  final Widget Function(BuildContext context, ScrollController controller) builder;

  @override
  State<ScrollArrows> createState() => _ScrollArrowsState();
}

class _ScrollArrowsState extends State<ScrollArrows> {
  final ScrollController _controller = ScrollController();
  bool _canLeft = false;
  bool _canRight = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update() {
    if (!mounted || !_controller.hasClients) return;
    final pos = _controller.position;
    final left = pos.pixels > 4;
    final right = pos.pixels < pos.maxScrollExtent - 4;
    if (left != _canLeft || right != _canRight) {
      setState(() {
        _canLeft = left;
        _canRight = right;
      });
    }
  }

  void _scrollBy(double direction) {
    if (!_controller.hasClients) return;
    final pos = _controller.position;
    final target = (pos.pixels + direction * pos.viewportDimension * 0.8)
        .clamp(0.0, pos.maxScrollExtent);
    _controller.animateTo(target, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final list = SizedBox(
      height: widget.height,
      child: NotificationListener<ScrollMetricsNotification>(
        // Re-check when the content or window size changes.
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _update());
          return false;
        },
        child: widget.builder(context, _controller),
      ),
    );
    if (ZynkLayout.isCompact(context)) return list;

    return Stack(
      children: [
        list,
        if (_canLeft)
          Positioned(
            left: 4,
            top: 0,
            bottom: 0,
            child: Center(child: _ArrowButton(icon: Icons.chevron_left_rounded, onTap: () => _scrollBy(-1))),
          ),
        if (_canRight)
          Positioned(
            right: 4,
            top: 0,
            bottom: 0,
            child: Center(child: _ArrowButton(icon: Icons.chevron_right_rounded, onTap: () => _scrollBy(1))),
          ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
      elevation: 2,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 22, color: scheme.onSurface),
        ),
      ),
    );
  }
}
