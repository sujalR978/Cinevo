import 'package:cinevo/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class LottieDotsBackground extends StatelessWidget {
  final Widget child;
  final String assetPath;

  const LottieDotsBackground({
    super.key,
    required this.child,
    this.assetPath = 'assets/animations/dots_backgorund.json',
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Base dark background
        const ColoredBox(color: AppColors.midnightNavy),

        // 2. Subtle top violet glow
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.85),
              radius: 1.1,
              colors: [
                Color(0x337C3AED), // Keep or use AppColors.electricViolet.withValues(alpha: 0.2)
                AppColors.transparent,
              ],
            ),
          ),
        ),

        // 3. Looping Lottie dots (ignores taps, isolated repaint layer)
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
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

        // 4. Screen content on top
        child,
      ],
    );
  }
}
