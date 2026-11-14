import 'package:flutter/material.dart';

class TeacherBeeHero extends StatelessWidget {
  const TeacherBeeHero({super.key, this.height = 260});

  final double height;

  static const _teacherAsset = 'assets/images/landing_teacher.webp';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _teacherAsset,
      fit: BoxFit.contain,
      width: double.infinity,
      height: height,
    );
  }
}
