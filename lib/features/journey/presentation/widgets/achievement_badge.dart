import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/entities.dart';

/// Soft rounded-hexagon achievement badge.
class AchievementBadge extends StatelessWidget {
  const AchievementBadge({
    super.key,
    required this.achievement,
    this.size = 72,
    this.onTap,
    this.showRewardDot = false,
  });

  final Achievement achievement;
  final double size;
  final VoidCallback? onTap;

  /// Shows a small gift marker when the badge reward is still unclaimed.
  final bool showRewardDot;

  /// A started badge keeps its category colour; an untouched badge drops to
  /// grey. Progress badges sit near full opacity so the art stays clear; the
  /// progress count below the badge marks them unfinished.
  static const _startedOpacity = 0.95;
  static const _untouchedOpacity = 0.3;

  /// Share of [size] taken by the hexagon. The margin left over is room for
  /// what spills past the shape — the drop shadow. A badge
  /// sits flush against the top of its tile inside a scroll view that clips, so
  /// that room has to belong to the badge's own box or the effects come out with
  /// a flat edge. Everything else here is measured from the hexagon rather than
  /// from [size] so the artwork stays put when the box changes.
  static const shapeFraction = 0.75;

  /// Box a badge needs to draw its hexagon [shapeSize] across.
  static double boxFor(double shapeSize) => shapeSize / shapeFraction;

  /// Finished artwork is keyed by achievement rather than icon. The unified
  /// images share the same shape and lighting, while Explorer keeps its current
  /// artwork. Anything absent here keeps the drawn hexagon.
  static const _artByAchievement = <String, String>{
    'first_hello': 'assets/images/badges/first_hello_unified.webp',
    'first_lesson': 'assets/images/badges/first_lesson_unified.webp',
    'first_mission': 'assets/images/badges/first_mission_unified.webp',
    'beginner': 'assets/images/badges/beginner_unified.webp',
    'study_time': 'assets/images/badges/study_time_unified.webp',
    'bookworm': 'assets/images/badges/bookworm_unified.webp',
    'scholar': 'assets/images/badges/scholar_unified.webp',
    'banana_graduate': 'assets/images/badges/banana_graduate_unified.webp',
    'say_hello': 'assets/images/badges/say_hello_unified.webp',
    'talkative': 'assets/images/badges/talkative_unified.webp',
    'smooth_speaker': 'assets/images/badges/smooth_speaker_unified.webp',
    'conversation_master':
        'assets/images/badges/conversation_master_unified.webp',
    'streak_3': 'assets/images/badges/streak_3_unified.webp',
    'streak_7': 'assets/images/badges/streak_7_unified.webp',
    'streak_14': 'assets/images/badges/streak_14_unified.webp',
    'streak_30': 'assets/images/badges/streak_30_unified.webp',
    'crystal_clear': 'assets/images/badges/crystal_clear_unified.webp',
    'no_hint_hero': 'assets/images/badges/no_hint_hero_unified.webp',
    'english_only': 'assets/images/badges/english_only_unified.webp',
    'perfect_mission': 'assets/images/badges/perfect_mission_unified.webp',
    'clear_voice': 'assets/images/badges/clear_voice_unified.webp',
    'perfect_drill': 'assets/images/badges/perfect_drill_unified.webp',
    'daily_life_explorer': 'assets/images/badges/daily_life_explorer.webp',
    'travel_explorer': 'assets/images/badges/travel_explorer.webp',
    'social_explorer': 'assets/images/badges/social_explorer.webp',
    'work_career_explorer': 'assets/images/badges/work_career_explorer.webp',
    'survival_explorer': 'assets/images/badges/survival_explorer.webp',
  };

  static String? artForAchievement(String achievementId) =>
      _artByAchievement[achievementId];

  static Color colorForCategory(AchievementCategory category) {
    switch (category) {
      case AchievementCategory.gettingStarted:
        return AppColors.achievementGettingStarted;
      case AchievementCategory.learning:
        return AppColors.achievementLearning;
      case AchievementCategory.speaking:
        return AppColors.achievementSpeaking;
      case AchievementCategory.consistency:
        return AppColors.achievementConsistency;
      case AchievementCategory.skill:
        return AppColors.achievementSkill;
      case AchievementCategory.explorer:
        return AppColors.achievementExplorer;
      case AchievementCategory.unknown:
        return AppColors.mutedGray;
    }
  }

  static IconData iconForKey(String iconKey) {
    switch (iconKey) {
      case 'hand':
        return Icons.waving_hand_rounded;
      case 'speech_bubble':
        return Icons.chat_bubble_rounded;
      case 'target':
        return Icons.flag_rounded;
      case 'sprout':
        return Icons.eco_rounded;
      case 'open_book':
        return Icons.menu_book_rounded;
      case 'stack_of_books':
        return Icons.auto_stories_rounded;
      case 'graduation_cap':
        return Icons.school_rounded;
      case 'trophy':
        return Icons.emoji_events_rounded;
      case 'smile':
        return Icons.sentiment_satisfied_alt_rounded;
      case 'two_speech_bubbles':
        return Icons.forum_rounded;
      case 'microphone':
        return Icons.mic_rounded;
      case 'crown':
        return Icons.workspace_premium_rounded;
      case 'fire_3':
      case 'fire_7':
      case 'fire_14':
      case 'fire_30':
        return Icons.local_fire_department_rounded;
      case 'crystal':
        return Icons.diamond_rounded;
      case 'shield_check':
        return Icons.verified_user_rounded;
      case 'speech_bubble_en':
        return Icons.translate_rounded;
      case 'bullseye':
        return Icons.crisis_alert_rounded;
      case 'briefcase':
        return Icons.work_rounded;
      case 'emergency':
        return Icons.medical_services_rounded;
      case 'coffee_cup':
        return Icons.coffee_rounded;
      case 'fork_spoon':
        return Icons.restaurant_rounded;
      case 'airplane':
        return Icons.flight_rounded;
      case 'hotel_bell':
        return Icons.hotel_rounded;
      default:
        return Icons.star_rounded;
    }
  }

  /// The hexagon itself: painted artwork when the badge has some, otherwise the
  /// drawn shape. Artwork carries its own rim, so the rarity border only shows
  /// on drawn badges; the glow and crown are stacked outside either way.
  Widget _body({
    required double shape,
    required Color color,
    required bool unlocked,
  }) {
    Widget drawn() => _HexagonBadgeBody(
          size: shape,
          color: color,
          rarity: achievement.rarity,
          unlocked: unlocked,
          icon: iconForKey(achievement.iconKey),
        );

    final art = artForAchievement(achievement.achievementId);
    if (art == null) return drawn();

    return SizedBox(
      width: shape,
      height: shape,
      child: Image.asset(
        art,
        // Art is a pointy-top hexagon like the drawn one, so containing it in
        // the square leaves the same footprint.
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => drawn(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.isUnlocked;
    final inProgress = !unlocked && achievement.progress > 0;
    final active = unlocked || inProgress;
    final categoryColor = colorForCategory(achievement.category);
    final shape = size * shapeFraction;
    final margin = (size - shape) / 2;

    Widget badge = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: unlocked
                ? 1
                : (inProgress ? _startedOpacity : _untouchedOpacity),
            child: active
                ? _body(shape: shape, color: categoryColor, unlocked: unlocked)
                : ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      0.2126,
                      0.7152,
                      0.0722,
                      0,
                      0,
                      0.2126,
                      0.7152,
                      0.0722,
                      0,
                      0,
                      0.2126,
                      0.7152,
                      0.0722,
                      0,
                      0,
                      0,
                      0,
                      0,
                      1,
                      0,
                    ]),
                    child: _body(
                      shape: shape,
                      color: categoryColor,
                      unlocked: false,
                    ),
                  ),
          ),
          if (unlocked && (!showRewardDot || !achievement.isClaimable))
            Positioned(
              top: margin,
              right: margin,
              child: Container(
                width: shape * 0.315,
                height: shape * 0.315,
                decoration: const BoxDecoration(
                  color: AppColors.missionCompletedGreen,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: shape * 0.2,
                  color: AppColors.white,
                ),
              ),
            ),
          if (showRewardDot && achievement.isClaimable)
            Positioned(
              top: margin + shape * 0.022,
              right: margin,
              child: Container(
                width: shape * 0.225,
                height: shape * 0.225,
                decoration: BoxDecoration(
                  color: const Color(0xFFE84D4D),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: badge,
    );
  }
}

class _HexagonBadgeBody extends StatelessWidget {
  const _HexagonBadgeBody({
    required this.size,
    required this.color,
    required this.rarity,
    required this.unlocked,
    required this.icon,
  });

  final double size;
  final Color color;
  final AchievementRarity rarity;
  final bool unlocked;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final borderColor = switch (rarity) {
      AchievementRarity.rare => AppColors.achievementSilver,
      AchievementRarity.legendary => AppColors.achievementGold,
      _ => Colors.white.withValues(alpha: 0.55),
    };
    final borderWidth = switch (rarity) {
      AchievementRarity.rare => 2.5,
      AchievementRarity.legendary => 3.0,
      _ => 1.5,
    };

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RoundedHexagonPainter(
          fillColor: color,
          borderColor: unlocked ? borderColor : Colors.white54,
          borderWidth: borderWidth,
          showHighlight: unlocked,
        ),
        child: Center(
          child: Icon(
            icon,
            size: size * 0.42,
            color: AppColors.white,
            shadows: const [
              Shadow(
                color: Color(0x33000000),
                blurRadius: 4,
                offset: Offset(0, 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundedHexagonPainter extends CustomPainter {
  _RoundedHexagonPainter({
    required this.fillColor,
    required this.borderColor,
    required this.borderWidth,
    required this.showHighlight,
  });

  final Color fillColor;
  final Color borderColor;
  final double borderWidth;
  final bool showHighlight;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _roundedHexagonPath(size, cornerRadius: size.width * 0.12);

    // Blur and offset are fractions of the shape, not fixed pixels, so the
    // shadow always lands inside the margin the badge reserves for it. A fixed
    // 4px blur reached ~12px past a 57px hexagon and got clipped flat.
    final shadowPaint = Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.043);
    canvas.save();
    canvas.translate(0, size.width * 0.026);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(fillColor, Colors.white, 0.18)!,
          fillColor,
          Color.lerp(fillColor, Colors.black, 0.08)!,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, fillPaint);

    if (showHighlight) {
      final highlightPath = _roundedHexagonPath(
        Size(size.width * 0.72, size.height * 0.42),
        cornerRadius: size.width * 0.08,
      );
      canvas.save();
      canvas.translate(size.width * 0.14, size.height * 0.1);
      canvas.drawPath(
        highlightPath,
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );
      canvas.restore();
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..color = borderColor,
    );
  }

  Path _roundedHexagonPath(Size size, {required double cornerRadius}) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) / 2;
    final points = List<Offset>.generate(6, (i) {
      final angle = (-math.pi / 2) + (i * math.pi / 3);
      return Offset(cx + r * math.cos(angle), cy + r * math.sin(angle));
    });

    final path = Path();
    for (var i = 0; i < 6; i++) {
      final prev = points[(i + 5) % 6];
      final curr = points[i];
      final next = points[(i + 1) % 6];
      final toPrev = (prev - curr);
      final toNext = (next - curr);
      final lenPrev = toPrev.distance;
      final lenNext = toNext.distance;
      final inset = math.min(cornerRadius, math.min(lenPrev, lenNext) / 2);
      final p1 = curr + toPrev * (inset / lenPrev);
      final p2 = curr + toNext * (inset / lenNext);
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _RoundedHexagonPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.showHighlight != showHighlight;
  }
}
