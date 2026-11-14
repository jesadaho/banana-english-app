import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.rating,
    this.size = 14,
    this.maxStars = 5,
  });

  final int rating;
  final double size;
  final int maxStars;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxStars, (index) {
        final filled = index < rating.clamp(0, maxStars);
        return Padding(
          padding: EdgeInsets.only(right: index < maxStars - 1 ? 2 : 0),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: filled ? AppColors.journeyProgress : AppColors.skillTrack,
          ),
        );
      }),
    );
  }
}
