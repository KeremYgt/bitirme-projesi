import 'package:flutter/material.dart';

class AnimasyonluListeElemani extends StatefulWidget {
  final int index;
  final Widget child;
  final int delayMilliseconds;
  final int durationMilliseconds;

  const AnimasyonluListeElemani({
    super.key,
    required this.index,
    required this.child,
    this.delayMilliseconds = 70,
    this.durationMilliseconds = 500,
  });

  @override
  State<AnimasyonluListeElemani> createState() => _AnimasyonluListeElemaniState();
}

class _AnimasyonluListeElemaniState extends State<AnimasyonluListeElemani>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMilliseconds),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _startAnimation();
  }

  void _startAnimation() async {
    await Future.delayed(
      Duration(milliseconds: widget.index * widget.delayMilliseconds),
    );
    if (mounted) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.child,
      ),
    );
  }
}
