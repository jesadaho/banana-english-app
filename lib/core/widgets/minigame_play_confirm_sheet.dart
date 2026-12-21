import 'package:flutter/material.dart';

import '../config/content_locale.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../../features/home/presentation/widgets/rewarded_banana_card.dart';
import '../../features/referral/presentation/invite_friends_card.dart';
import 'shared_widgets.dart';

/// Shared minigame start sheet:
/// `[icon] Game name` → topic title → blurb → N questions → 🍌 cost Play
class MinigamePlayConfirmSheet extends StatelessWidget {
  const MinigamePlayConfirmSheet({
    super.key,
    required this.gameName,
    required this.topicTitle,
    required this.blurb,
    required this.questionsLabel,
    required this.playLabel,
    required this.cost,
    required this.canPlay,
    required this.onPlay,
    this.gameIconAsset,
    this.gameIcon,
    this.gameIconColor,
    this.gameEmoji,
    this.english = true,
    this.aboveButton,
    this.insufficientBananas = false,
    this.showPlayButton = true,
  });

  final String gameName;
  final String topicTitle;
  final String blurb;
  final String questionsLabel;
  final String playLabel;
  final int cost;
  final bool canPlay;
  final VoidCallback? onPlay;
  final String? gameIconAsset;
  final IconData? gameIcon;
  final Color? gameIconColor;
  final String? gameEmoji;
  final bool english;

  /// Shown between the details and Play, e.g. a preload progress bar.
  final Widget? aboveButton;

  /// Swaps the Play label for "not enough bananas" and offers the invite CTA.
  final bool insufficientBananas;

  /// When false, hide the banana Play CTA (e.g. Level Test cooldown).
  final bool showPlayButton;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
          const SizedBox(height: AppSpacing.lg),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _GameIcon(
                    asset: gameIconAsset,
                    icon: gameIcon,
                    iconColor: gameIconColor,
                    emoji: gameEmoji,
                  ),
                  if (gameName.trim().isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        gameName,
                        textAlign: TextAlign.center,
                        style: textStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoal,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                topicTitle,
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                  height: 1.2,
                ),
              ),
              if (blurb.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  blurb,
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedGray,
                    height: 1.35,
                  ),
                ),
              ],
              if (questionsLabel.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  questionsLabel,
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (aboveButton != null) ...[
            aboveButton!,
            const SizedBox(height: AppSpacing.sm),
          ],
          if (insufficientBananas) ...[
            const RewardedBananaCard(),
            const InviteFriendsCard(),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (showPlayButton)
            PrimaryButton(
              label: insufficientBananas
                  ? (english ? 'Not enough bananas' : 'กล้วยไม่พอ')
                  : playLabel,
              enabled: canPlay,
              onPressed: canPlay ? onPlay : null,
              leading: cost > 0
                  ? _BananaCostLeading(enabled: canPlay, cost: cost)
                  : null,
            ),
        ],
      ),
    );
  }
}

class _GameIcon extends StatelessWidget {
  const _GameIcon({this.asset, this.icon, this.iconColor, this.emoji});

  final String? asset;
  final IconData? icon;
  final Color? iconColor;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: asset != null
          ? Image.asset(
              asset!,
              width: 28,
              height: 28,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Text(
                emoji ?? '🎮',
                style: AppTheme.emoji(22),
              ),
            )
          : icon != null
              ? Icon(icon, size: 26, color: iconColor ?? AppColors.charcoal)
              : Text(emoji ?? '🎮', style: AppTheme.emoji(22)),
    );
  }
}

class _BananaCostLeading extends StatelessWidget {
  const _BananaCostLeading({required this.enabled, required this.cost});

  final bool enabled;
  final int cost;

  @override
  Widget build(BuildContext context) {
    final costColor = enabled ? AppColors.charcoal : AppColors.mutedGray;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.levelCardYellow
                : AppColors.levelCardYellow.withValues(alpha: 0.6),
            shape: BoxShape.circle,
          ),
          child: Image.asset(
            'assets/images/home/banana_icon.webp',
            width: 20,
            height: 20,
            errorBuilder: (_, __, ___) => Text('🍌', style: AppTheme.emoji(16)),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$cost',
          style: AppTheme.latin(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: costColor,
          ),
        ),
      ],
    );
  }
}

/// Blurbs for minigame confirm sheets.
abstract final class MinigameConfirmCopy {
  static String sayItBlurb(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'Read Thai, then say it in English'
          : 'อ่านภาษาไทย แล้วพูดเป็นภาษาอังกฤษ';

  static String emojiSpeakBlurb(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'See an emoji, say the word'
          : 'ดู Emoji แล้วพูดคำ';

  static String sayItGameName(ContentLocale locale) => 'Say It in English';

  static String emojiSpeakGameName(ContentLocale locale) => 'Emoji Speak';

  static String wordCardsGameName(ContentLocale locale) => 'Word Cards';

  static String wordCardsBlurb(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'Remember the cards, then say the one that stays'
          : 'จำการ์ด แล้วพูดคำของใบที่ถูกเลือก';

  static String newWordsBlurb(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'Listen, repeat, and remember new words'
          : 'ฟัง พูดตาม และจำคำใหม่';

  static String newWordsGameName(ContentLocale locale) => 'New Words';

  static String describeItBlurb(ContentLocale locale) => ContentLocaleResolver
          .isEnglish(locale)
      ? 'Look at the picture, listen to the question, then answer in English'
      : 'ดูภาพ ฟังคำถาม แล้วตอบเป็นภาษาอังกฤษ';

  static String describeItGameName(ContentLocale locale) => 'See & Say';

  static String listenUpBlurb(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'Listen to the clip, then say the answer'
          : 'ฟังเสียง แล้วพูดคำตอบ';

  static String timeHopBlurb(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'Hear the chant, then say each verb in the right time'
          : 'ฟังเพลง แล้วพูดคำกริยาให้ตรงกับช่วงเวลา';

  static String listenDrillBlurb(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'Listen to the sentence, then tap the words in order'
          : 'ฟังประโยค แล้วแตะคำเรียงให้ถูก';

  static String levelTestGameName(ContentLocale locale) => 'Level test';

  static String levelTestBlurb(ContentLocale locale) =>
      ContentLocaleResolver.englishLevelTestBlurb(locale);
}
