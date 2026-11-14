import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Level Test bands above every course we ship today (A2 → B1 path is
/// coming, B1 → B2). These learners land on Games after the test.
const placementAboveCourseBands = {'A2', 'B1'};

/// Debug preview only: pretend the learner's Level Test band is this.
final debugPlacementBandOverrideProvider = StateProvider<String?>((ref) => null);

/// Next course name to promise for [band], or null if [band] has a course.
String? placementComingCourseFor(String? band) {
  switch (band?.trim()) {
    case 'A2':
      return 'B1';
    case 'B1':
      return 'B2';
    default:
      return null;
  }
}

/// One-time card on the Games tab for A2 / B1 learners after onboarding: explains that their
/// level is above our lessons and why the games are the right practice.
class GamesAboveCourseCard extends ConsumerStatefulWidget {
  const GamesAboveCourseCard({super.key, required this.english});

  final bool english;

  @override
  ConsumerState<GamesAboveCourseCard> createState() =>
      _GamesAboveCourseCardState();
}

class _GamesAboveCourseCardState extends ConsumerState<GamesAboveCourseCard> {
  bool _dismissed = false;

  Future<void> _dismiss() async {
    setState(() => _dismissed = true);
    ref.read(debugPlacementBandOverrideProvider.notifier).state = null;
    try {
      await ref
          .read(sharedPreferencesProvider)
          .setBool(AppConstants.gamesAboveCourseIntroPendingKey, false);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    // Games stays mounted in the tab shell: a new Debug preview must bring the
    // card back after it was dismissed.
    ref.listen<String?>(debugPlacementBandOverrideProvider, (prev, next) {
      if (next != null && _dismissed) setState(() => _dismissed = false);
    });
    if (_dismissed) return const SizedBox.shrink();
    final debugBand = ref.watch(debugPlacementBandOverrideProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    // Onboarding only — a retest from Growth does not bring the card back.
    final pending =
        prefs.getBool(AppConstants.gamesAboveCourseIntroPendingKey) ?? false;
    if (debugBand == null && !pending) return const SizedBox.shrink();
    final band = debugBand ??
        ref.watch(userProfileProvider).valueOrNull?.placementPublicResult;
    final next = placementComingCourseFor(band);
    if (band == null || next == null) return const SizedBox.shrink();

    final en = widget.english;
    final text = en ? AppTheme.latin : AppTheme.thai;
    final title = en
        ? 'Your level: $band — above our lessons!'
        : 'ระดับของคุณ $band สูงกว่าบทเรียนที่เรามีตอนนี้';
    final body = en
        ? 'Our $next course is on the way. Until then, the games are the best '
            'practice for you: speak faster and more fluently, grow your '
            'vocabulary, and explain ideas in longer sentences. Pick any game '
            'below.'
        : 'คอร์ส $next กำลังจะมา ระหว่างนี้แนะนำให้เล่นเกม เพื่อฝึกพูดให้คล่อง'
            'และเร็วขึ้น เพิ่มคลังคำศัพท์ และฝึกอธิบายเป็นประโยคยาวๆ '
            'เลือกเกมที่ชอบด้านล่างได้เลย';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.journeyProfileCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.bananaYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/onboarding_v2/teacher_b_avatar.webp',
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const SizedBox(width: 40, height: 40),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: text(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.headingBrown,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: text(fontSize: 14, color: AppColors.textBody, height: 1.5),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.bananaYellow,
                foregroundColor: AppColors.charcoal,
              ),
              onPressed: _dismiss,
              child: Text(
                en ? 'Got it' : 'เข้าใจแล้ว',
                style: text(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
