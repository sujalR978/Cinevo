import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class CinevoLoader extends StatelessWidget {
  final double size;

  const CinevoLoader({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Lottie.asset(
        'assets/animations/loading.json',
        repeat: true,
        fit: BoxFit.contain,
      ),
    );
  }
}
