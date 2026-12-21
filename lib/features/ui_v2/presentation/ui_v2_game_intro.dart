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

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final sayIt = spec.kind == MinigamePlayKind.sayIt;
    final color = sayIt ? const Color(0xFF438FD0) : const Color(0xFF299E8E);
    final pale = sayIt ? const Color(0xFFE4F4FF) : const Color(0xFFDAFAF4);
    final art = sayIt
        ? 'assets/images/ui_v2/say-it.png'
        : 'assets/images/ui_v2/new-words.png';
    final kicker = sayIt
        ? ContentLocaleResolver.uiV2SpeakPractice(locale)
        : ContentLocaleResolver.uiV2VocabPractice(locale);
    final goal = sayIt
        ? ContentLocaleResolver.uiV2SayItGoal(locale)
        : ContentLocaleResolver.uiV2NewWordsGoal(locale);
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
              padding: const EdgeInsets.fromLTRB(18, 34, 18, 0),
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
                    child: Image.asset(art, fit: BoxFit.cover),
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
