import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../settings/domain/rate_app.dart';

/// Shows a star-rating + optional feedback bottom sheet after the first play
/// of a mini-game. Returns the submitted star count, or null if dismissed.
///
/// [gameId] is stored as `lessonId` in the backend (e.g. `game_say_it`,
/// `game_explain_it`).
Future<int?> maybeShowGameRatingSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String gameId,
}) async {
  final prefs = ref.read(sharedPreferencesProvider);
  if (!shouldShowGameRating(prefs, gameId)) return null;

  await markGameRatingShown(prefs, gameId);

  if (!context.mounted) return null;

  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GameRatingSheet(gameId: gameId),
  );
}

class _GameRatingSheet extends ConsumerStatefulWidget {
  const _GameRatingSheet({required this.gameId});

  final String gameId;

  @override
  ConsumerState<_GameRatingSheet> createState() => _GameRatingSheetState();
}

class _GameRatingSheetState extends ConsumerState<_GameRatingSheet> {
  int _rating = 0;
  bool _submitting = false;
  final TextEditingController _feedbackController = TextEditingController();

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  String? get _feedbackText {
    if (_rating >= 5) return null;
    final text = _feedbackController.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _submit() async {
    if (_submitting || _rating < 1) return;
    setState(() => _submitting = true);

    try {
      await ref.read(lessonRepositoryProvider).submitRating(
            lessonId: widget.gameId,
            stars: _rating,
            feedback: _feedbackText,
          );
    } catch (e) {
      debugPrint('Game rating submit failed: $e');
    }

    if (!mounted) return;
    Navigator.of(context).pop(_rating);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.skillTrack,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            ContentLocaleResolver.gameRatingAsk(locale),
            textAlign: TextAlign.center,
            style: (isEn ? AppTheme.latin : AppTheme.thai)(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            ContentLocaleResolver.gameRatingHint(locale),
            textAlign: TextAlign.center,
            style: AppTheme.caption(english: isEn),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              final filled = star <= _rating;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: IconButton(
                  onPressed:
                      _submitting ? null : () => setState(() => _rating = star),
                  iconSize: 44,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: filled
                        ? AppColors.journeyProgress
                        : AppColors.skillTrack,
                  ),
                ),
              );
            }),
          ),
          if (_rating > 0 && _rating < 5) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                ContentLocaleResolver.lessonRatingFeedbackAsk(locale),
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
                hintText:
                    ContentLocaleResolver.lessonRatingFeedbackHint(locale),
                hintStyle: AppTheme.caption(english: isEn),
                filled: true,
                fillColor: AppColors.creamBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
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
          const SizedBox(height: AppSpacing.lg),
          if (_rating > 0)
            PrimaryButton(
              label: ContentLocaleResolver.lessonRatingContinue(locale),
              enabled: !_submitting,
              onPressed: () => unawaited(_submit()),
              leading: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.mutedGray,
                      ),
                    )
                  : null,
            )
          else
            Text(
              ContentLocaleResolver.lessonRatingTapStars(locale),
              style: AppTheme.caption(english: isEn),
            ),
        ],
      ),
    );
  }
}
