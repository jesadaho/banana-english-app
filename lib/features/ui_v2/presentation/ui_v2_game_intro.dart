import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../minigames/domain/minigame_play_intro.dart';
import 'ui_v2_chrome.dart';

class UiV2GameIntroBody extends StatelessWidget {
  const UiV2GameIntroBody({
    super.key,
    required this.locale,
    required this.spec,
    required this.code,
    required this.balance,
    required this.playLabel,
    required this.canPlay,
    required this.onBack,
    required this.onPlay,
    this.invite,
  });

  final ContentLocale locale;
  final MinigamePlayIntroSpec spec;
  final String code;
  final int balance;
  final String playLabel;
  final bool canPlay;
  final VoidCallback onBack;
  final VoidCallback? onPlay;
  final Widget? invite;

  static ({
    Color color,
    Color pale,
    String art,
    String kicker,
    String goal,
    bool cover,
  }) _lookFor(MinigamePlayKind kind, ContentLocale locale) {
    switch (kind) {
      case MinigamePlayKind.sayIt:
        return (
          color: const Color(0xFF438FD0),
          pale: const Color(0xFFE4F4FF),
          art: 'assets/images/ui_v2/say-it.png',
          kicker: ContentLocaleResolver.uiV2SpeakPractice(locale),
          goal: ContentLocaleResolver.uiV2SayItGoal(locale),
          cover: true,
        );
      case MinigamePlayKind.newWords:
        return (
          color: const Color(0xFF299E8E),
          pale: const Color(0xFFDAFAF4),
          art: 'assets/images/ui_v2/new-words.png',
          kicker: ContentLocaleResolver.uiV2VocabPractice(locale),
          goal: ContentLocaleResolver.uiV2NewWordsGoal(locale),
          cover: true,
        );
      case MinigamePlayKind.emojiSpeak:
        return (
          color: const Color(0xFFE0A020),
          pale: const Color(0xFFFFF4CC),
          art: 'assets/images/emoji_speak/intro_art.jpg',
          kicker: ContentLocaleResolver.uiV2SpeakPractice(locale),
          goal: ContentLocaleResolver.uiV2EmojiSpeakGoal(locale),
          cover: true,
        );
      case MinigamePlayKind.describeIt:
        return (
          color: const Color(0xFFE85A7A),
          pale: const Color(0xFFFFE4EC),
          art: 'assets/images/describe_it/intro_art.jpg',
          kicker: ContentLocaleResolver.uiV2SpeakPractice(locale),
          goal: ContentLocaleResolver.uiV2SeeAndSayGoal(locale),
          cover: true,
        );
      case MinigamePlayKind.listenUp:
      case MinigamePlayKind.listenDrill:
        return (
          color: const Color(0xFF6B5BD2),
          pale: const Color(0xFFEDE9FF),
          art: MinigamePlayIntroSpec.listenUpIntroArtAsset,
          kicker: ContentLocaleResolver.uiV2ListenPractice(locale),
          goal: ContentLocaleResolver.uiV2ListenUpGoal(locale),
          cover: true,
        );
      case MinigamePlayKind.timeHop:
        return (
          color: const Color(0xFF6B5BD2),
          pale: const Color(0xFFEDE9FF),
          art: 'assets/images/time_hop/intro_art.jpg',
          kicker: ContentLocaleResolver.uiV2SpeakPractice(locale),
          goal: ContentLocaleResolver.uiV2SayItGoal(locale),
          cover: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final look = _lookFor(spec.kind, locale);
    final color = look.color;
    final pale = look.pale;
    final art = look.art;
    final kicker = look.kicker;
    final goal = look.goal;
    final minutes = spec.estimatedSeconds != null && spec.estimatedMinutes <= 0
        ? ContentLocaleResolver.learnEstimatedDuration(
            estimatedMinutes: spec.estimatedMinutes,
            estimatedSeconds: spec.estimatedSeconds,
            locale: locale,
          )
        : ContentLocaleResolver.uiV2Minutes(spec.estimatedMinutes, locale);

    return ColoredBox(
      color: UiV2Colors.page,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 0),
              child: Row(
                children: [
                  UiV2RoundBack(onPressed: onBack),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.uiV2PracticeCode(code, locale),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B5543),
                      ),
                    ),
                  ),
                  UiV2BananaBalance(balance: balance),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: pale,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: color.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: look.cover
                        ? Image.asset(art, fit: BoxFit.cover)
                        : Center(
                            child: Image.asset(art, width: 148, height: 148),
                          ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 23, 24, 0),
              child: Column(
                children: [
                  Text(
                    kicker,
                    style: textStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    spec.gameName,
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: UiV2Colors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    spec.titleFor(english: en),
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: UiV2Colors.ink,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    goal,
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: const Color(0xFF74665B),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F0E9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      minutes,
                      style: textStyle(
                        fontSize: 13,
                        color: const Color(0xFF7B6D62),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                children: [
                  if (invite != null) ...[
                    invite!,
                    const SizedBox(height: 10),
                  ],
                  UiV2PrimaryButton(
                    label: playLabel,
                    cost: spec.bananaCost > 0 ? spec.bananaCost : null,
                    enabled: canPlay,
                    textStyle: textStyle,
                    onPressed: canPlay ? onPlay : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
