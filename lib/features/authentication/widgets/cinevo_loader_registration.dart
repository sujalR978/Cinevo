import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class CinevoLoaderRegistration extends StatelessWidget {
  final double size;

  const CinevoLoaderRegistration({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Lottie.asset(
        'assets/animations/loading_register.json',
        repeat: true,
        fit: BoxFit.contain,
      ),
    );
  }
}
