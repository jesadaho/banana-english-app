import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../chat_room/domain/teacher_banana_lottie_config.dart';
import '../../settings/domain/rate_app.dart';

/// Pre-result star rating (every chapter opener `N.1` always; others ~10%).
///
/// The first visit has no Skip / Don't ask again. Later visits can dismiss.
/// Skip leaves without submitting. Don't ask again sets
/// [AppConstants.feedbackPromptDisabledKey]. A comment may grant bananas.
/// 5★ triggers the native store review sheet once (no interstitial).
class LessonRatingScreen extends ConsumerStatefulWidget {
  const LessonRatingScreen({
    super.key,
    this.lessonId,
    this.sessionId,
    this.nextRoute,
  });

  final String? lessonId;
  final String? sessionId;

  /// Where to go after rating (e.g. `/lesson-result/greetings`).
  final String? nextRoute;

  /// Same idle pose learners see in chat.
  static String get teacherAsset => TeacherBananaLottieConfig.poseAsset(
      TeacherBananaLottieConfig.frameClosed);

  @override
  ConsumerState<LessonRatingScreen> createState() => _LessonRatingScreenState();
}

class _LessonRatingScreenState extends ConsumerState<LessonRatingScreen> {
  int _rating = 0;
  bool _submitting = false;
  int? _bananasGranted;
  final TextEditingController _feedbackController = TextEditingController();

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  void _leave([int? stars]) {
    goPendingResultLocation(
      context,
      ref,
      next: widget.nextRoute,
      popResult: stars,
    );
  }

  Future<void> _skip() async {
    if (_submitting || _isFirstPrompt) return;
    await markLessonRatingShown(ref.read(sharedPreferencesProvider));
    if (!mounted) return;
    _leave();
  }

  Future<void> _dontAskAgain() async {
    if (_submitting || _isFirstPrompt) return;
    final prefs = ref.read(sharedPreferencesProvider);
    await markLessonRatingShown(prefs);
    await markFeedbackPromptDisabled(prefs);
    if (!mounted) return;
    _leave();
  }

  void _selectStars(int stars) {
    if (_submitting) return;
    setState(() => _rating = stars);
  }

  String? get _feedbackText {
    final text = _feedbackController.text.trim();
    return text.isEmpty ? null : text;
  }

  bool get _isFirstPrompt =>
      !hasShownLessonRating(ref.read(sharedPreferencesProvider));

  Future<void> _goAfterSubmit({required int stars}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (stars == 5) {
      await maybePromptStoreRatingAfterFiveStars(prefs);
      if (!mounted) return;
    }
    _leave(stars);
  }

  Future<void> _submit() async {
    if (_submitting || _rating < 1) return;
    setState(() => _submitting = true);

    final stars = _rating;
    final lessonId = widget.lessonId?.trim();
    var granted = 0;
    await markLessonRatingShown(ref.read(sharedPreferencesProvider));
    if (lessonId != null && lessonId.isNotEmpty) {
      try {
        final result = await ref.read(lessonRepositoryProvider).submitRating(
              lessonId: lessonId,
              stars: stars,
              sessionId: widget.sessionId,
              feedback: _feedbackText,
            );
        granted = result.bananasGranted;
        await markLessonRatingSubmitted(
          ref.read(sharedPreferencesProvider),
          lessonId,
        );
        if (result.bananaBalance != null) {
          await ref.read(sharedPreferencesProvider).setInt(
                AppConstants.bananaBalanceKey,
                result.bananaBalance!,
              );
        }
        if (granted > 0) {
          ref.invalidate(userProfileProvider);
        }
      } catch (e, st) {
        debugPrint('Lesson rating submit failed: $e\n$st');
      }
    }

    if (!mounted) return;
    if (granted > 0) {
      setState(() => _bananasGranted = granted);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
    }

    if (!mounted) return;
    await _goAfterSubmit(stars: stars);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md + bottomInset,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpacing.lg),
                      const _TeacherBeeHero(),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        ContentLocaleResolver.lessonRatingFinished(locale),
                        textAlign: TextAlign.center,
                        style: AppTheme.caption(
                          english: isEn,
                          color: AppColors.statsStreakIconFg,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        ContentLocaleResolver.lessonRatingAsk(locale),
                        textAlign: TextAlign.center,
                        style: StandaloneFlowTypography.title(english: isEn),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        ContentLocaleResolver.lessonRatingHint(locale),
                        textAlign: TextAlign.center,
                        style: StandaloneFlowTypography.subtitle(english: isEn),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.cardBorder),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.landingBrown
                                  .withValues(alpha: 0.06),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(5, (index) {
                                  final star = index + 1;
                                  final filled = star <= _rating;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: IconButton(
                                      onPressed: _submitting
                                          ? null
                                          : () => _selectStars(star),
                                      iconSize: 44,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      icon: Icon(
                                        filled
                                            ? Icons.star_rounded
                                            : Icons.star_outline_rounded,
                                        color: filled
                                            ? AppColors.journeyProgress
                                            : AppColors.skillTrack,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              if (_rating > 0) ...[
                                const SizedBox(height: AppSpacing.md),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    ContentLocaleResolver
                                        .lessonRatingFeedbackAsk(locale),
                                    style: AppTheme.caption(english: isEn)
                                        .copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                TextField(
                                  controller: _feedbackController,
                                  enabled: !_submitting,
                                  maxLines: 3,
                                  maxLength: 500,
                                  textInputAction: TextInputAction.done,
                                  style: AppTheme.body(english: isEn),
                                  decoration: InputDecoration(
                                    hintText: ContentLocaleResolver
                                        .lessonRatingFeedbackHint(locale),
                                    hintStyle: AppTheme.caption(english: isEn),
                                    filled: true,
                                    fillColor: AppColors.creamBackground,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: AppColors.bananaYellow,
                                        width: 1.5,
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.all(14),
                                    counterText: '',
                                  ),
                                ),
                              ],
                              if (_bananasGranted != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                _BananaBonusChip(
                                  bananas: _bananasGranted!,
                                  locale: locale,
                                  isEn: isEn,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: _rating > 0
                                    ? PrimaryButton(
                                        key: const ValueKey('continue'),
                                        label: ContentLocaleResolver
                                            .lessonRatingContinue(locale),
                                        enabled: !_submitting,
                                        onPressed: () => unawaited(_submit()),
                                        leading: _submitting
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: AppColors.mutedGray,
                                                ),
                                              )
                                            : null,
                                      )
                                    : Text(
                                        key: const ValueKey('hint'),
                                        ContentLocaleResolver
                                            .lessonRatingTapStars(locale),
                                        style: AppTheme.caption(english: isEn),
                                      ),
                              ),
                              if (!_isFirstPrompt) ...[
                                const SizedBox(height: AppSpacing.sm),
                                SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: OutlinedButton(
                                    onPressed: _submitting
                                        ? null
                                        : () => unawaited(_skip()),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.landingBrown,
                                      side: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: Text(
                                      ContentLocaleResolver.lessonRatingSkip(
                                        locale,
                                      ),
                                      style: StandaloneFlowTypography
                                          .secondaryButton(
                                        english: isEn,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                InkWell(
                                  onTap: _submitting
                                      ? null
                                      : () => unawaited(_dontAskAgain()),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
                                    child: Text(
                                      ContentLocaleResolver
                                          .lessonRatingDontAskAgain(locale),
                                      style: StandaloneFlowTypography
                                              .captionAction(english: isEn)
                                          .copyWith(
                                        color: AppColors.mutedGray,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BananaBonusChip extends StatelessWidget {
  const _BananaBonusChip({
    required this.bananas,
    required this.locale,
    required this.isEn,
  });

  final int bananas;
  final ContentLocale locale;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bananaYellow.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        ContentLocaleResolver.lessonRatingCommentBonus(bananas, locale),
        style: AppTheme.caption(english: isEn).copyWith(
          fontWeight: FontWeight.w800,
          color: AppColors.charcoal,
        ),
      ),
    );
  }
}

/// Chat-style Teacher B cropped in a circle with soft brand rings.
class _TeacherBeeHero extends StatelessWidget {
  const _TeacherBeeHero();

  static const _avatarSize = 132.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 176,
      height: 176,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 176,
            height: 176,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.bananaYellow.withValues(alpha: 0.22),
            ),
          ),
          Container(
            width: 154,
            height: 154,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.journeyProfileCard.withValues(alpha: 0.9),
            ),
          ),
          Container(
            width: _avatarSize,
            height: _avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              border: Border.all(color: AppColors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: AppColors.landingBrown.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: ColoredBox(
              color: AppColors.introResultBg,
              // Same framing as chat (contain + bottom), then 2× zoom so
              // head + Hawaiian shirt fill the circle.
              child: Transform.translate(
                offset: const Offset(-3, 10),
                child: Transform.scale(
                  scale: 2,
                  alignment: Alignment.center,
                  child: Align(
                    alignment: Alignment.center,
                    child: Image.asset(
                      LessonRatingScreen.teacherAsset,
                      height: _avatarSize * 1.05,
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (_, __, ___) => Image.asset(
                        TeacherBananaLottieConfig.fallbackPng,
                        height: _avatarSize * 1.05,
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 22,
            bottom: 22,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.missionCompletedGreen,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.landingBrown.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 16,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
