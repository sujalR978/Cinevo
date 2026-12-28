import 'package:cinevo/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class LottieDotsBackground extends StatelessWidget {
  final Widget child;
  final String assetPath;
  final double dotsOpacity;

  const LottieDotsBackground({
    super.key,
    required this.child,
    this.assetPath = 'assets/animations/dots_background.json', // or dots_backgorund.json if not renamed
    this.dotsOpacity = 0.35, // Adjust between 0.0 and 1.0
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Base dark background
        const ColoredBox(color: AppColors.midnightNavy),

        // 2. Subtle top violet glow (lower alpha here to dim the glow too)
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.85),
              radius: 1.1,
              colors: [
                AppColors.electricViolet.withValues(alpha: 0.12),
                AppColors.transparent,
              ],
            ),
          ),
        ),

        // 3. Looping Lottie dots with reduced opacity
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: Opacity(
                opacity: dotsOpacity,
                child: Lottie.asset(
                  assetPath,
                  fit: BoxFit.cover,
                  repeat: true,
                  animate: true,
                  frameRate: FrameRate.max,
                  errorBuilder: (context, error, stackTrace) {
                    debugPrint('Lottie load error ($assetPath): $error');
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ),

        // 4. Screen content on top
        child,
      ],
    );
  }
}
