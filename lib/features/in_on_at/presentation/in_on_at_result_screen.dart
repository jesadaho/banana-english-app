import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../membership/membership_providers.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../../subscription/subscription_access.dart';
import '../data/in_on_at_repository.dart';
import '../domain/in_on_at_content.dart';
import '../domain/in_on_at_item.dart';
import 'in_on_at_start.dart';
import 'widgets/in_on_at_miss_sheet.dart';
import 'widgets/in_on_at_triangle.dart';

/// Shared minigame result UI; details = words grouped by triangle tier.
class InOnAtResultScreen extends ConsumerStatefulWidget {
  const InOnAtResultScreen({super.key, required this.topicId, this.args});

  final String topicId;
  final InOnAtResultArgs? args;

  @override
  ConsumerState<InOnAtResultScreen> createState() => _InOnAtResultScreenState();
}

class _InOnAtResultScreenState extends ConsumerState<InOnAtResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(recordPresaleGamePlay(ref));
      unawaited(_reportComplete());
    });
  }

  /// Marks `in_on_at:<topic>` played so the path's in · on · at node completes.
  Future<void> _reportComplete() async {
    final args = widget.args;
    if (args == null || args.rounds.isEmpty) return;
    try {
      await ref.read(miniGameRepositoryProvider).complete(
            'in_on_at:${widget.topicId}',
            correctCount: args.correctCount,
            totalCount: args.rounds.length,
          );
      await refreshLearnPaths(ref);
    } catch (e) {
      debugPrint('in on at complete failed: $e');
    }
  }

  @override
  void dispose() {
    unawaited(_bgmPlayer.dispose());
    super.dispose();
  }

  Future<void> _playBgmOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(
        AssetSource('audio/intro_result_bgm.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('in · on · at result BGM failed: $e');
    }
  }

  Future<void> _playAgain() async {
    if (_starting) return;
    setState(() => _starting = true);
    final started = await startInOnAtPlay(
      context: context,
      ref: ref,
      topicId: widget.topicId,
    );
    if (!mounted) return;
    setState(() => _starting = false);
    // Play again always opens the triangle explainer first.
    if (started) context.go(InOnAtRoutes.learn(widget.topicId));
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final args = widget.args ??
        InOnAtResultArgs(topicId: widget.topicId, rounds: const [], discoveredBefore: 0);
    final progress = ref.watch(inOnAtProgressProvider);
    final topic = InOnAtContent.topicById(widget.topicId);

    final correct = args.correctCount;
    // Rebuild when tier changes; lock check uses read inside helpers.
    ref.watch(effectiveSubscriptionProvider);
    final locked = inOnAtLockedFor(ref, widget.topicId);
    final total = args.rounds.isEmpty ? InOnAtContent.dealCount : args.rounds.length;
    final discoveredAfter = progress.discoveredCount(widget.topicId);
    final poolSize = topic?.poolSize ?? InOnAtContent.poolFor(widget.topicId).length;

    return MinigameResultView(
      theme: MinigameResultTheme.sayIt,
      correct: correct,
      total: total,
      perfect: correct == total && total == InOnAtContent.dealCount,
      textStyle: textStyle,
      subtitle: en
          ? 'You said $correct out of $total'
          : 'พูดถูก $correct จาก $total คำ',
      extra: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DiscoveredCard(
            before: args.discoveredBefore,
            after: discoveredAfter,
            poolSize: poolSize == 0 ? 1 : poolSize,
            english: en,
          ),
          if (locked) ...[
            const SizedBox(height: 12),
            _ProUpsellCard(
              english: en,
              onTap: () => openInOnAtPaywall(context, ref, widget.topicId),
            ),
          ],
        ],
      ),
      detailsTitle: args.rounds.isEmpty
          ? null
          : (en ? 'Sorted by the triangle' : 'เรียงตามชั้นของสามเหลี่ยม'),
      details: args.rounds.isEmpty ? null : _TierGroups(rounds: args.rounds),
      playAgainLabel: locked
          ? (en ? 'Play more with Pro' : 'เล่นต่อด้วย Banana Pro')
          : (en ? 'Play Again' : 'เล่นอีกครั้ง'),
      onPlayAgain: _starting ? null : _playAgain,
      primaryLabel: en ? 'Continue' : 'ต่อไป',
      onPrimary: () => context.go(InOnAtRoutes.hub),
    );
  }
}

/// Free users after their one round: what Banana Pro unlocks here.
class _ProUpsellCard extends StatelessWidget {
  const _ProUpsellCard({required this.english, required this.onTap});

  final bool english;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF16233F),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD93D), size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      english ? 'Practise in · on · at as much as you like' : 'ฝึก in · on · at ได้ไม่จำกัด',
                      style: AppTheme.thai(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      english ? 'Plus Mix mode, with Banana Pro' : 'พร้อมโหมด Mix กับ Banana Pro',
                      style: AppTheme.thai(fontSize: 13, color: const Color(0xFFD7E6FF)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiscoveredCard extends StatelessWidget {
  const _DiscoveredCard({
    required this.before,
    required this.after,
    required this.poolSize,
    required this.english,
  });

  final int before;
  final int after;
  final int poolSize;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final added = (after - before).clamp(0, poolSize);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5E9),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.eco_rounded, color: InOnAtColors.correct),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  english
                      ? 'Found $after / $poolSize words'
                      : 'เจอแล้ว $after / $poolSize คำ',
                  style: AppTheme.thai(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: InOnAtColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (after / poolSize).clamp(0, 1).toDouble(),
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE3E5EA),
                    color: AppColors.accentGreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  english ? 'This round +$added new' : 'รอบนี้ +$added คำใหม่',
                  style: AppTheme.thai(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: added > 0 ? InOnAtColors.correct : AppColors.mutedGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TierGroups extends StatelessWidget {
  const _TierGroups({required this.rounds});

  final List<InOnAtRoundResult> rounds;

  @override
  Widget build(BuildContext context) {
    final misses = rounds.where((r) => !r.success).take(2).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final answer in InOnAtContent.answers) ...[
          if (answer != 'in') const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: InOnAtColors.fill(answer),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  answer,
                  style: AppTheme.latin(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in rounds.where((r) => r.item.answer == answer))
                      _WordChip(round: r),
                  ],
                ),
              ),
            ],
          ),
        ],
        if (misses.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.touch_app_rounded,
                size: 16,
                color: Color(0xFF8A5A00),
              ),
              const SizedBox(width: 4),
              Text(
                'แตะคำสีเหลืองเพื่อดูว่าทำไม',
                style: AppTheme.thai(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF8A5A00),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6D6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final m in misses)
                  Text.rich(
                    TextSpan(
                      style: AppTheme.thai(
                        fontSize: 13,
                        color: AppColors.headingBrown,
                        height: 1.5,
                      ),
                      children: [
                        TextSpan(
                          text: m.item.answerPhrase,
                          style: AppTheme.latin(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.headingBrown,
                          ),
                        ),
                        TextSpan(text: ' · ${m.item.reasonTh}'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({required this.round});

  final InOnAtRoundResult round;

  @override
  Widget build(BuildContext context) {
    final miss = !round.success;
    final chip = Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: miss ? const Color(0xFFFFF6D6) : const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: miss ? InOnAtColors.atFill : AppColors.cardBorder,
          width: miss ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            round.item.word,
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          if (miss && round.heardPrep != null) ...[
            const SizedBox(width: 4),
            Text(
              '(พูด ${round.heardPrep})',
              style: AppTheme.thai(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF8A5A00),
              ),
            ),
          ],
          if (miss) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.help_outline_rounded,
              size: 15,
              color: Color(0xFF8A5A00),
            ),
          ],
        ],
      ),
    );
    if (!miss) return chip;
    return Semantics(
      button: true,
      label: 'ดูคำอธิบาย ${round.item.answerPhrase}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showInOnAtMissSheet(context, round),
        child: chip,
      ),
    );
  }
}
