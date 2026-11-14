import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';

enum LiveTalkLeaveChoice { leave, stay }

class LiveTalkLeaveResult {
  const LiveTalkLeaveResult({
    required this.choice,
    this.rating,
    this.feedback,
  });

  final LiveTalkLeaveChoice choice;

  /// `up` or `down` when the learner tapped a thumb.
  final String? rating;
  final String? feedback;
}

Future<LiveTalkLeaveResult?> showLiveTalkLeaveSheet({
  required BuildContext context,
  required ContentLocale locale,
  required bool isHost,
  required bool showRating,
}) {
  return showModalBottomSheet<LiveTalkLeaveResult>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _LiveTalkLeaveSheet(
        locale: locale,
        isHost: isHost,
        showRating: showRating,
      );
    },
  );
}

class _LiveTalkLeaveSheet extends StatefulWidget {
  const _LiveTalkLeaveSheet({
    required this.locale,
    required this.isHost,
    required this.showRating,
  });

  final ContentLocale locale;
  final bool isHost;
  final bool showRating;

  @override
  State<_LiveTalkLeaveSheet> createState() => _LiveTalkLeaveSheetState();
}

class _LiveTalkLeaveSheetState extends State<_LiveTalkLeaveSheet> {
  String? _rating;
  final _feedback = TextEditingController();

  @override
  void dispose() {
    _feedback.dispose();
    super.dispose();
  }

  void _pop(LiveTalkLeaveChoice choice) {
    final note = _feedback.text.trim();
    Navigator.of(context).pop(
      LiveTalkLeaveResult(
        choice: choice,
        rating: choice == LiveTalkLeaveChoice.leave ? _rating : null,
        feedback: choice == LiveTalkLeaveChoice.leave &&
                _rating == 'down' &&
                note.isNotEmpty
            ? note
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = widget.locale;
    final english = ContentLocaleResolver.isEnglish(locale);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                ContentLocaleResolver.liveTalkLeaveTitle(locale),
                textAlign: TextAlign.center,
                style: AppTheme.h1(english: english, fontSize: 24),
              ),
              if (widget.isHost) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  ContentLocaleResolver.liveTalkEndBody(locale),
                  textAlign: TextAlign.center,
                  style: AppTheme.body(english: english),
                ),
              ],
              if (widget.showRating) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  ContentLocaleResolver.liveTalkLeaveRatingAsk(locale),
                  textAlign: TextAlign.center,
                  style: AppTheme.h2(english: english, fontSize: 18),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _ThumbButton(
                        icon: Icons.thumb_up_outlined,
                        selected: _rating == 'up',
                        onTap: () => setState(() => _rating = 'up'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _ThumbButton(
                        icon: Icons.thumb_down_outlined,
                        selected: _rating == 'down',
                        onTap: () => setState(() => _rating = 'down'),
                      ),
                    ),
                  ],
                ),
                if (_rating == 'down') ...[
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _feedback,
                    maxLines: 2,
                    maxLength: 500,
                    textInputAction: TextInputAction.done,
                    style: AppTheme.body(english: english),
                    decoration: InputDecoration(
                      hintText:
                          ContentLocaleResolver.liveTalkLeaveDownHint(locale),
                      hintStyle: AppTheme.caption(english: english),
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
              ],
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: () => _pop(LiveTalkLeaveChoice.leave),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.charcoal,
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: AppTheme.latin(
                      fontSize: 18,
                      fontWeight: AppTheme.buttonWeight,
                      color: AppColors.charcoal,
                    ),
                  ),
                  child: Text(
                    ContentLocaleResolver.liveTalkLeaveConfirm(locale),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => _pop(LiveTalkLeaveChoice.stay),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  ContentLocaleResolver.liveTalkLeaveStay(locale),
                  style: AppTheme.body(
                    english: english,
                    color: AppColors.textSecondary,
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

class _ThumbButton extends StatelessWidget {
  const _ThumbButton({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.charcoal,
          backgroundColor:
              selected ? AppColors.levelCardYellow : AppColors.white,
          side: BorderSide(
            color: selected ? AppColors.bananaYellow : AppColors.cardBorder,
            width: selected ? 2 : 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Icon(icon, size: 26),
      ),
    );
  }
}
