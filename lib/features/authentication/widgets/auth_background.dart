import 'dart:async';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class AuthBackground extends StatefulWidget {
  final Widget child;
  final double videoOpacity;
  final double overlayOpacity;
  final bool loop;

  const AuthBackground({
    super.key,
    required this.child,
    this.videoOpacity = 0.55,
    this.overlayOpacity = 0.35,
    this.loop = false,
  });

  @override
  State<AuthBackground> createState() => _AuthBackgroundState();
}

class _AuthBackgroundState extends State<AuthBackground> {
  VideoPlayerController? _videoController;
  Timer? _initDelayTimer;
  bool _isVideoReady = false;

  @override
  void initState() {
    super.initState();
    // Wait until the route transition finishes so the transition stays smooth.
    _initDelayTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _initializeVideo();
    });
  }

  @override
  void didUpdateWidget(covariant AuthBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controller = _videoController;
    if (oldWidget.loop != widget.loop && controller != null && _isVideoReady) {
      controller.setLooping(widget.loop);
      if (widget.loop) {
        controller.removeListener(_handleVideoEnd);
        if (!controller.value.isPlaying) controller.play();
      } else {
        controller.addListener(_handleVideoEnd);
      }
    }
  }

  Future<void> _initializeVideo() async {
    final controller = VideoPlayerController.asset(
      'assets/videos/cinevo_splash.mp4',
    );
    _videoController = controller;

    try {
      await controller.initialize();
      if (!mounted) return;

      await controller.setLooping(widget.loop);
      await controller.setVolume(0);

      if (!widget.loop) {
        controller.addListener(_handleVideoEnd);
      }

      setState(() => _isVideoReady = true);
      await controller.play();
    } catch (e) {
      debugPrint('Auth background video error: $e');
    }
  }

  void _handleVideoEnd() {
    final controller = _videoController;
    if (controller == null) return;
    final value = controller.value;
    if (value.isInitialized &&
        value.position >= value.duration &&
        value.isPlaying) {
      controller.pause();
    }
  }

  @override
  void dispose() {
    _initDelayTimer?.cancel();
    _videoController?.removeListener(_handleVideoEnd);
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _videoController;
    final hasValidSize =
        _isVideoReady && controller != null && controller.value.size.width > 0;

    // Exact visual equivalent of Opacity(videoOpacity) + overlayOpacity,
    // without forcing a full-screen GPU saveLayer every frame.
    final effectiveOverlayAlpha =
        (1.0 - widget.videoOpacity * (1.0 - widget.overlayOpacity)).clamp(
          0.0,
          1.0,
        );

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.midnightNavy),

        if (hasValidSize)
          RepaintBoundary(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),

        ColoredBox(
          color: AppColors.midnightNavy.withValues(
            alpha: effectiveOverlayAlpha,
          ),
        ),

        const Positioned.fill(
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.78),
                  radius: 0.75,
                  colors: [
                    Color(0x387C3AED), // electricViolet at 0.22 alpha
                    AppColors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        widget.child,
      ],
    );
  }
}
