import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Banner that slides to the next page by itself and can also be swiped.
/// Auto sliding pauses while the member is touching it.
class HeroSlider extends StatefulWidget {
  const HeroSlider({
    super.key,
    required this.children,
    this.height = 270,
    this.interval = const Duration(seconds: 4),
    this.dotsInside = false,
    this.onPageChanged,
  });

  final List<Widget> children;

  /// Called with the page number each time the banner moves to another page.
  final ValueChanged<int>? onPageChanged;
  final double height;
  final Duration interval;

  /// Draw the dots on the pictures (white) instead of below them.
  final bool dotsInside;

  @override
  State<HeroSlider> createState() => _HeroSliderState();
}

class _HeroSliderState extends State<HeroSlider> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.children.length < 2) return;
    _timer = Timer.periodic(widget.interval, (_) {
      if (!_controller.hasClients) return;
      final next = (_page + 1) % widget.children.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _timer?.cancel();
    } else if (n is ScrollEndNotification) {
      _startTimer();
    }
    return false;
  }

  Widget _dots(Color active, Color idle) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < widget.children.length; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == _page ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: i == _page ? active : idle,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final pages = SizedBox(
      height: widget.height,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: PageView(
          controller: _controller,
          onPageChanged: (i) {
            setState(() => _page = i);
            widget.onPageChanged?.call(i);
          },
          children: widget.children,
        ),
      ),
    );
    if (widget.dotsInside) {
      return Stack(
        children: [
          pages,
          Positioned(
            right: 16,
            bottom: 16,
            child: _dots(Colors.white, Colors.white54),
          ),
        ],
      );
    }
    return Column(
      children: [
        pages,
        const SizedBox(height: 10),
        _dots(AppColors.green, AppColors.border),
      ],
    );
  }
}
