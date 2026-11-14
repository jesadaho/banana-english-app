import 'package:flutter/material.dart';

class IntroResultHero extends StatelessWidget {
  const IntroResultHero({super.key, this.height = 144});

  final double height;

  static const _asset = 'assets/images/intro_result_hero.webp';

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
