import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'basics_lessons.dart';
import 'everyday_english_course.dart';

class LearnCategory {
  const LearnCategory({
    required this.id,
    required this.iconAsset,
    required this.title,
    required this.description,
    required this.lessonCount,
    required this.progressColor,
    required this.isAvailable,
    this.progress = 0,
  });

  final String id;
  final String iconAsset;
  final String title;
  final String description;
  final int lessonCount;
  final Color progressColor;
  final bool isAvailable;
  final double progress;
}

const learnCategories = [
  LearnCategory(
    id: 'basics',
    iconAsset: 'assets/images/learn/basics.webp',
    title: 'Foundations',
    description: 'Build your speaking foundation.',
    lessonCount: BasicsLessons.totalCount,
    progressColor: AppColors.journeyProgress,
    isAvailable: true,
  ),
  LearnCategory(
    id: 'everyday_english',
    iconAsset: 'assets/images/learn/everyday_english.webp',
    title: 'English Adventure',
    description: 'Practice English in real-life situations.',
    lessonCount: EverydayEnglishCourse.totalCount,
    progressColor: AppColors.everydayEnglishSky,
    isAvailable: true,
  ),
  LearnCategory(
    id: 'business_english',
    iconAsset: 'assets/images/learn/business_english.webp',
    title: 'Business English',
    description: 'Speak confidently at work and meetings',
    lessonCount: 10,
    progressColor: AppColors.categoryPurpleAccent,
    isAvailable: false,
  ),
  LearnCategory(
    id: 'grammar',
    iconAsset: 'assets/images/learn/grammar.webp',
    title: 'Grammar',
    description: 'Master sentence structure and rules',
    lessonCount: 14,
    progressColor: AppColors.categoryBlueAccent,
    isAvailable: false,
  ),
];
