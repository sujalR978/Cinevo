import 'dart:async';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  VideoPlayerController? _videoController;

  Timer? _splashTimer;
  bool _isVideoReady = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();

    // Navigate after 5 seconds.
    _splashTimer = Timer(const Duration(seconds: 5), _finishSplash);
  }

  Future<void> _initializeVideo() async {
    final controller = VideoPlayerController.asset(
      'assets/videos/cinevo_splash.mp4',
    );
    _videoController = controller;

    try {
      await controller.initialize();
      if (!mounted) return;

      await controller.setLooping(true);
      await controller.setVolume(0);

      setState(() => _isVideoReady = true);
      await controller.play();
    } catch (e) {
      debugPrint('Splash video error: $e');
      // The timer still navigates if video loading fails.
    }
  }

  Future<void> _finishSplash() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    if (_isVideoReady) {
      await _videoController?.pause();
    }

    if (!mounted) return;
    widget.onFinished();
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _videoController;
    final hasValidSize =
        _isVideoReady && controller != null && controller.value.size.width > 0;

    return Scaffold(
      backgroundColor: AppColors.midnightNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background video without Opacity saveLayer.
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

          // Equivalent dark navy overlay (0.30 video opacity + 0.35 overlay).
          ColoredBox(color: AppColors.midnightNavy.withValues(alpha: 0.805)),

          // App logo, title, and tagline.
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // App Logo Photo with soft neon purple glow
                Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.neonPurple.withValues(alpha: 0.45),
                        blurRadius: 32,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/images/cinevo_logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.cardBlue,
                        child: const Icon(
                          Icons.movie_creation_outlined,
                          size: 48,
                          color: AppColors.neonPurple,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // CINEVO Title
                const Text(
                  'CINEVO',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 7,
                    color: AppColors.pureWhite,
                    shadows: [
                      Shadow(color: AppColors.neonPurple, blurRadius: 25),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Tagline
                const Text(
                  'CINEMA. REIMAGINED.',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 3,
                    color: AppColors.softLavender,
                  ),
                ),
              ],
            ),
          ),

          const Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.neonPurple,
                  backgroundColor: AppColors.cardBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
