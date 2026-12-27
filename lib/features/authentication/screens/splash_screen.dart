import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _videoController;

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
    _videoController = VideoPlayerController.asset(
      'assets/videos/cinevo_splash.mp4',
    );

    try {
      await _videoController.initialize();

      if (!mounted) return;

      await _videoController.setLooping(true);
      await _videoController.setVolume(0);

      setState(() {
        _isVideoReady = true;
      });

      await _videoController.play();
    } catch (e) {
      debugPrint('Splash video error: $e');
      // The timer still navigates if video loading fails.
    }
  }

  void _finishSplash() {
    if (_hasNavigated || !mounted) return;

    _hasNavigated = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _splashTimer?.cancel();

    if (_isVideoReady) {
      _videoController.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080D1F),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background video with reduced opacity.
          if (_isVideoReady)
            Opacity(
              opacity: 0.30,
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController.value.size.width,
                  height: _videoController.value.size.height,
                  child: VideoPlayer(_videoController),
                ),
              ),
            ),

          // Dark navy overlay.
          Container(color: const Color(0xFF080D1F).withValues(alpha: 0.35)),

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
                        color: const Color(0xFFA855F7).withValues(alpha: 0.45),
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
                        color: const Color(0xFF172344),
                        child: const Icon(
                          Icons.movie_creation_outlined,
                          size: 48,
                          color: Color(0xFFA855F7),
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
                    color: Color(0xFFF8FAFC),
                    shadows: [Shadow(color: Color(0xFFA855F7), blurRadius: 25)],
                  ),
                ),

                const SizedBox(height: 12),

                // Tagline
                const Text(
                  'CINEMA. REIMAGINED.',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 3,
                    color: Color(0xFFC4B5FD),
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
                  color: Color(0xFFA855F7), // Neon Purple
                  backgroundColor: Color(0xFF172344), // Card Blue track
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
