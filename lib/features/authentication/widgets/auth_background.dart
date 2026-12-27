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
  bool _isVideoReady = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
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
    _videoController?.removeListener(_handleVideoEnd);
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _videoController;
    final hasValidSize =
        _isVideoReady && controller != null && controller.value.size.width > 0;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.midnightNavy),

        if (hasValidSize)
          SizedBox.expand(
            child: Opacity(
              opacity: widget.videoOpacity,
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
          ),

        Container(
          color: AppColors.midnightNavy.withValues(
            alpha: widget.overlayOpacity,
          ),
        ),

        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.78),
                radius: 0.75,
                colors: [
                  AppColors.electricViolet.withValues(alpha: 0.22),
                  AppColors.transparent,
                ],
              ),
            ),
          ),
        ),

        widget.child,
      ],
    );
  }
}
