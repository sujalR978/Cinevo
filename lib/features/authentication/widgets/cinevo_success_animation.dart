import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class CinevoSuccessAnimation extends StatefulWidget {
  final double size;
  final VoidCallback? onCompleted;

  const CinevoSuccessAnimation({super.key, this.size = 180, this.onCompleted});

  @override
  State<CinevoSuccessAnimation> createState() => _CinevoSuccessAnimationState();
}

class _CinevoSuccessAnimationState extends State<CinevoSuccessAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onCompleted?.call();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Lottie.asset(
        'assets/animations/success.json',
        controller: _controller,
        repeat: false,
        fit: BoxFit.contain,
        onLoaded: (composition) {
          _controller
            ..duration = composition.duration
            ..forward();
        },
      ),
    );
  }
}
