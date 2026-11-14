import 'package:flutter/material.dart';

class LandingHeroes extends StatelessWidget {
  const LandingHeroes({super.key, this.height = 260});

  final double height;

  static const _asset = 'assets/images/landing_heroes.webp';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _asset,
      fit: BoxFit.contain,
      width: double.infinity,
      height: height,
    );
  }
}
