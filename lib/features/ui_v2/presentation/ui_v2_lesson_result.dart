import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/ui_v2_lesson_stats.dart';
import 'ui_v2_chrome.dart';
import 'ui_v2_transitions.dart';

class UiV2LessonResultBody extends StatelessWidget {
  const UiV2LessonResultBody({
    super.key,
    required this.locale,
    required this.lessonTitle,
    required this.stats,
    required this.hasNext,
    required this.leaving,
    required this.onReplay,
    required this.onContinue,
    required this.onHome,
  });

  final ContentLocale locale;
  final String lessonTitle;
  final UiV2LessonStats? stats;
  final bool hasNext;
  final bool leaving;
  final VoidCallback onReplay;
  final VoidCallback onContinue;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final spoken = stats?.spokenTurns ?? 0;
    final accuracy = stats?.accuracyPercent;
    final elapsed = formatUiV2Elapsed(stats?.elapsedSec ?? 0);

    return ColoredBox(
      color: UiV2Colors.page,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    // Pieces come in top to bottom; the count-up and ding
                    // land as the speak card arrives.
                    const UiV2Enter(
                      delay: Duration.zero,
                      dy: 10,
                      fromScale: 0.85,
                      child: _ResultArt(),
                    ),
                    UiV2Enter(
                      delay: const Duration(milliseconds: 120),
                      child: Text(
                        lessonTitle.toUpperCase(),
                        style: textStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFA9751C),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    UiV2Enter(
                      delay: const Duration(milliseconds: 170),
                      fromScale: 0.9,
                      child: Text(
                        ContentLocaleResolver.uiV2SpeakSuccess(locale),
                        textAlign: TextAlign.center,
                        style: textStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: UiV2Colors.ink,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
                      child: Column(
                        children: [
                          UiV2Enter(
                            delay: const Duration(milliseconds: 250),
                            child: Container(
                              width: double.infinity,
                              constraints: const BoxConstraints(minHeight: 126),
                              decoration: BoxDecoration(
                                color: UiV2Colors.speakBg,
                                borderRadius: BorderRadius.circular(23),
                                border: Border.all(
                                    color: UiV2Colors.speakLine, width: 1.5),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xFFC5E7F7),
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    ContentLocaleResolver.uiV2YouTriedSpeaking(
                                        locale),
                                    style: textStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: UiV2Colors.speakInk,
                                    ),
                                  ),
                                  // Counts up as the result ding plays (350 ms in).
                                  TweenAnimationBuilder<double>(
                                    key: const ValueKey('ui_v2_spoken_count'),
                                    tween:
                                        Tween(begin: 0, end: spoken.toDouble()),
                                    duration: Duration(
                                      milliseconds:
                                          MediaQuery.maybeDisableAnimationsOf(
                                                    context,
                                                  ) ??
                                                  false
                                              ? 0
                                              : 1050,
                                    ),
                                    curve: const Interval(
                                      0.33,
                                      1,
                                      curve: Curves.easeOutCubic,
                                    ),
                                    builder: (context, value, _) => Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: '${value.round()} ',
                                            style: const TextStyle(
                                              fontFamily: 'LilitaOne',
                                              fontSize: 54,
                                              height: 1.1,
                                              color: UiV2Colors.speakInk,
                                            ),
                                          ),
                                          TextSpan(
                                            text:
                                                ContentLocaleResolver.uiV2Times(
                                                    locale),
                                            style: textStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: UiV2Colors.speakInk,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          UiV2Enter(
                            delay: const Duration(milliseconds: 330),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _StatTile(
                                    value:
                                        accuracy == null ? '—' : '$accuracy%',
                                    label: ContentLocaleResolver.uiV2Accuracy(
                                        locale),
                                    textStyle: textStyle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StatTile(
                                    value: elapsed,
                                    label: ContentLocaleResolver.uiV2TimeUsed(
                                        locale),
                                    textStyle: textStyle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            UiV2Enter(
              delay: const Duration(milliseconds: 440),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFE9DED0),
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: OutlinedButton.icon(
                    onPressed: leaving ? null : onReplay,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(ContentLocaleResolver.learnAgainCta(locale)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 56),
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF3B3028),
                      side: const BorderSide(
                          color: Color(0xFFDCCDBA), width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: textStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            UiV2Enter(
              delay: const Duration(milliseconds: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: UiV2PrimaryButton(
                  // Streak and rewards may still follow, so just "Next".
                  label: ContentLocaleResolver.uiV2Continue(locale),
                  enabled: !leaving,
                  textStyle: textStyle,
                  onPressed: leaving ? null : (hasNext ? onContinue : onHome),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ResultArt extends StatefulWidget {
  const _ResultArt();

  @override
  State<_ResultArt> createState() => _ResultArtState();
}

class _ResultArtState extends State<_ResultArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -5 * _controller.value),
        child: child,
      ),
      child: Image.asset(
        'assets/images/ui_v2/result-art.png',
        width: 220,
        height: 206,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Image.asset(
          'assets/images/ui_v2/teacher-full.png',
          width: 220,
          height: 206,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.textStyle,
  });

  final String value;
  final String label;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE9DED0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'LilitaOne',
              fontSize: 27,
              height: 1,
              color: UiV2Colors.ink,
            ),
          ),
          Text(
            label,
            style: textStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF786A5E),
            ),
          ),
        ],
      ),
    );
  }
}
