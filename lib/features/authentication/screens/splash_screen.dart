import 'package:cinevo/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;
  const new({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _videoController;

  bool _isVideoReady = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    _videoController = VideoPlayerController.asset(
      'assets/videos/cinevo_splash.mp4',
    );

    await _videoController.initialize();

    if (!mounted) return;

    await _videoController.setLooping(false);
    await _videoController.setVolume(0);

    _videoController.addListener(_checkVideoStatus);

    setState(() {
      _isVideoReady = true;
    });

    await _videoController.play();
  }

  void _checkVideoStatus() {
    if (!_videoController.value.isInitialized) return;

    final position = _videoController.value.position;
    final duration = _videoController.value.duration;

    if (duration > Duration.zero &&
        position >= duration &&
        !_videoController.value.isPlaying) {
      _finishSplash();
    }
  }

  void _finishSplash() {
    if (_hasNavigated || !mounted) return;

    _hasNavigated = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _videoController.removeListener(_checkVideoStatus);
    _videoController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.midnightNavy,
      body: SizedBox.expand(
        child: _isVideoReady ? FittedBox(
          fit:  BoxFit.cover,
          child: SizedBox(
            width: _videoController.value.size.width,
                  height: _videoController.value.size.height,
                  child: VideoPlayer(_videoController),
          ),
        ) 
        : const Center(
          child:  CircularProgressIndicator(
            color: AppColors.deepNavy,
            
          ),
        )
      ),
    );
  }
}
