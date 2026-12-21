import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart' show TtsMode;
import '../../chat_room/domain/lesson_talking_teacher.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../home/presentation/widgets/rewarded_banana_card.dart';
import '../../referral/presentation/invite_friends_card.dart';
import '../../subscription/subscription_access.dart';

/// Final Interview intro — clean hero art with Flutter-drawn chrome.
class ScenarioIntroScreen extends ConsumerStatefulWidget {
  const ScenarioIntroScreen({
    super.key,
    required this.scenarioId,
  });

  final String scenarioId;

  /// Keep in sync with API FINAL_INTERVIEW_JOHN.bananaCost (5) and the A2
  /// checkpoint bananaCost in the API course overlay (3).
  static int bananaCostFor(String scenarioId) {
    if (scenarioId == 'onboarding_interview_john' ||
        scenarioId == 'onboarding_placement_bee') {
      return 0;
    }
    return scenarioId.startsWith('a2_') ? 3 : 5;
  }

  @override
  ConsumerState<ScenarioIntroScreen> createState() =>
      _ScenarioIntroScreenState();
}

class _ScenarioIntroScreenState extends ConsumerState<ScenarioIntroScreen> {
  static const _cream = Color(0xFFFFFCF8);
  static const _navy = Color(0xFF1A2744);
  static const _johnHeroAsset =
      'assets/images/learn/scenario/final_interview_john_hero.jpg';
  static const _minnieHeroAsset =
      'assets/images/learn/scenario/final_interview_minnie_hero.jpg';
  static const _ninaHeroAsset =
      'assets/images/learn/scenario/a2_c08n10_nina_hero.jpg';

  static const _johnNarrationEn =
      "Ready for your final challenge with me? Let's use the English you've practiced.";
  static const _minnieNarrationEn =
      "Ready to show me what you've learned? Let's talk!";
  static const _ninaNarrationEn =
      "Hi! I'm Nina. Let's get to know each other!";
  static const _checkpointNarrationEn =
      "It's checkpoint time! Let's use everything you've learned in this zone.";

  bool get _isNina => widget.scenarioId == 'a2_c08n10';
  bool get _isCheckpoint =>
      widget.scenarioId.startsWith('a2_') && !_isNina;
  bool get _isMinnie => widget.scenarioId == 'final_interview_minnie';
  LessonTalkingTeacher get _teacher => _isNina || _isCheckpoint
      ? LessonTalkingTeacher.nina
      : (_isMinnie ? LessonTalkingTeacher.minnie : LessonTalkingTeacher.john);
  int get _bananaCost => ScenarioIntroScreen.bananaCostFor(widget.scenarioId);

  var _isStarting = false;
  var _isNarrating = false;
  var _narrationMuted = false;
  var _narrationGeneration = 0;

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playNarration());
    });
  }

  @override
  void dispose() {
    _narrationGeneration++;
    try {
      unawaited(_container.read(audioPlaybackServiceProvider).stop());
    } catch (_) {}
    try {
      unawaited(_container.read(ttsServiceProvider).stop());
    } catch (_) {}
    super.dispose();
  }

  String get _narrationEn => _isCheckpoint
      ? _checkpointNarrationEn
      : _isNina
          ? _ninaNarrationEn
          : (_isMinnie ? _minnieNarrationEn : _johnNarrationEn);

  Future<({String text, String? audioUrl})> _lookupIntroClip() async {
    try {
      final res = await ref.read(dioProvider).get<Map<String, dynamic>>(
            '/api/v2/tts/scenario-intro/${Uri.encodeComponent(widget.scenarioId)}',
          );
      final data = res.data ?? const <String, dynamic>{};
      final text = (data['introEn'] as String?)?.trim();
      final audioUrl = (data['audioUrl'] as String?)?.trim();
      return (
        text: (text != null && text.isNotEmpty) ? text : _narrationEn,
        audioUrl: (audioUrl != null && audioUrl.isNotEmpty) ? audioUrl : null,
      );
    } catch (_) {
      return (text: _narrationEn, audioUrl: null);
    }
  }

  Future<void> _playNarration() async {
    if (_narrationMuted || !mounted) return;
    final generation = ++_narrationGeneration;
    setState(() => _isNarrating = true);
    final clip = await _lookupIntroClip();
    if (!mounted || generation != _narrationGeneration || _narrationMuted) {
      return;
    }
    final teacher = _teacher;
    await ref.read(audioPlaybackServiceProvider).playTurn(
      textEn: clip.text,
      audioUrl: clip.audioUrl,
      ttsModeOverride: TtsMode.cloudGrpc,
      ttsVoiceOverride: teacher.ttsVoice,
      ttsPromptOverride: teacher.ttsPrompt,
      onComplete: () {
        if (!mounted || generation != _narrationGeneration) return;
        setState(() => _isNarrating = false);
      },
    );
    if (mounted && generation == _narrationGeneration && _isNarrating) {
      setState(() => _isNarrating = false);
    }
  }

  Future<void> _muteNarration() async {
    _narrationMuted = true;
    _narrationGeneration++;
    await ref.read(audioPlaybackServiceProvider).stop();
    await ref.read(ttsServiceProvider).stop();
    if (mounted) setState(() => _isNarrating = false);
  }

  Future<void> _handleBack() async {
    await _muteNarration();
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/learn');
    }
  }

  Future<void> _handleStart() async {
    if (_isStarting) return;
    if (!canAffordBananas(
        ref, ref.read(homeProfileProvider).bananaBalance, _bananaCost)) {
      unawaited(showOutOfBananasSheet(context, cost: _bananaCost));
      return;
    }
    setState(() => _isStarting = true);
    try {
      await _muteNarration();
      if (!mounted) return;
      final t = DateTime.now().millisecondsSinceEpoch;
      context.push('/chat/scenario/${widget.scenarioId}?t=$t');
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final canAfford = watchCanAffordBananas(
        ref, ref.watch(homeProfileProvider).bananaBalance, _bananaCost);
    final startLabel = canAfford
        ? ContentLocaleResolver.scenarioIntroStartLabel(locale)
        : ContentLocaleResolver.notEnoughBananasShortLabel(locale);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _cream,
        body: Column(
          children: [
            Expanded(
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_isCheckpoint)
                      const ColoredBox(
                        color: _navy,
                        child: Center(
                          child: Text('🏆', style: TextStyle(fontSize: 120)),
                        ),
                      )
                    else
                      Transform.scale(
                        scale: 1.1,
                        alignment: Alignment.topCenter,
                        child: Image.asset(
                          _isNina
                              ? _ninaHeroAsset
                              : (_isMinnie ? _minnieHeroAsset : _johnHeroAsset),
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: _navy,
                            child: Center(
                              child: Image.asset(
                                _isNina
                                    ? LessonTalkingTeacher.nina.fallbackPng
                                    : _isMinnie
                                        ? LessonTalkingTeacher.minnie.fallbackPng
                                        : LessonTalkingTeacher.john.fallbackPng,
                                height: 220,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x001A2744),
                            Color(0x001A2744),
                            Color(0xE61A2744),
                            _cream,
                          ],
                          stops: [0, 0.55, 0.88, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      top: padding.top + 8,
                      left: 20,
                      child: _GlassCircleButton(
                        icon: Icons.chevron_left_rounded,
                        semanticLabel:
                            ContentLocaleResolver.scenarioIntroBackLabel(
                                locale),
                        onTap: _handleBack,
                      ),
                    ),
                    Positioned(
                      left: 28,
                      right: 28,
                      bottom: 40,
                      child: _FinaleTitle(
                        locale: locale,
                        checkpoint: _isCheckpoint,
                        minnie: _isMinnie,
                        nina: _isNina,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 4, 24, padding.bottom + 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ContentLocaleResolver.scenarioIntroBody(locale),
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 16,
                      height: 1.4,
                      color: const Color(0xFF4A4F5C),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!canAfford) ...[
                    const RewardedBananaCard(),
                    const InviteFriendsCard(),
                    const SizedBox(height: 8),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: FilledButton(
                      onPressed:
                          _isStarting || !canAfford ? null : _handleStart,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.bananaYellow,
                        disabledBackgroundColor:
                            AppColors.bananaYellow.withValues(alpha: 0.6),
                        foregroundColor: const Color(0xFF1F2330),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        textStyle: textStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: _isStarting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Color(0xFF1F2330),
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'assets/images/home/banana_icon.webp',
                                  width: 22,
                                  height: 22,
                                  errorBuilder: (_, __, ___) =>
                                      const Text('🍌'),
                                ),
                                const SizedBox(width: 4),
                                Text('$_bananaCost'),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    startLabel,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                    ),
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

class _FinaleTitle extends StatelessWidget {
  const _FinaleTitle({
    required this.locale,
    this.checkpoint = false,
    this.minnie = false,
    this.nina = false,
  });

  final ContentLocale locale;
  final bool checkpoint;
  final bool minnie;
  final bool nina;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final badge = ContentLocaleResolver.scenarioIntroBadge(
      locale,
      checkpoint: checkpoint,
      chapterCheck: minnie || nina,
    );
    final title = ContentLocaleResolver.scenarioIntroTitle(
      locale,
      checkpoint: checkpoint,
      minnie: minnie,
      nina: nina,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(
              Icons.track_changes_rounded,
              size: 22,
              color: AppColors.bananaYellow,
            ),
            const SizedBox(width: 8),
            Text(
              badge,
              style: textStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: en ? 1.6 : 0.2,
                color: AppColors.bananaYellow,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: textStyle(
            fontSize: 34,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ).copyWith(
            shadows: const [
              Shadow(color: Color(0x66000000), blurRadius: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Material(
            color: Colors.white.withValues(alpha: 0.22),
            shape: CircleBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icon, color: Colors.white, size: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
