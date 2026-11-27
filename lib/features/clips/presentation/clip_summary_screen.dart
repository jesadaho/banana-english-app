import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../clip_analytics.dart';
import '../clips_access.dart';
import '../data/clips_repository.dart';
import '../domain/clip_models.dart';
import '../../membership/presentation/membership_routes.dart';
import '../../subscription/subscription_access.dart';
import 'clips_style.dart';

/// Summary after clip practice, following the Clips design overview.
class ClipSummaryScreen extends ConsumerWidget {
  const ClipSummaryScreen({
    super.key,
    required this.clip,
    required this.mode,
    required this.english,
    required this.total,
    required this.primaryValue,
    required this.primaryLabel,
    required this.missed,
  });

  final ClipCard clip;
  final ClipMode mode;
  final bool english;
  final int total;
  final String primaryValue;
  final String primaryLabel;
  final List<ClipSentence> missed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final next = _nextClip(ref);
    return Scaffold(
      backgroundColor: ClipColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            const _ResultBgm(),
            // Full width: otherwise the Stack is only as wide as the title
            // and the close button (left: 10) lands on top of the title.
            SizedBox(
              width: double.infinity,
              height: 52,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    english ? 'Practice summary' : 'สรุปการฝึก',
                    style: style(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: ClipColors.brown),
                  ),
                  Positioned(
                    left: 10,
                    child: IconButton(
                      onPressed: () => _close(context, ref, 'x'),
                      icon: const Icon(Icons.close_rounded,
                          color: ClipColors.brown),
                      tooltip: english ? 'Close' : 'ปิด',
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  const Center(
                    child: SizedBox(
                      width: 170,
                      height: 170,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: UserAvatar(
                              size: 170,
                              borderWidth: 0,
                              showShadow: false,
                            ),
                          ),
                          Positioned(
                              left: 12,
                              top: 28,
                              child: Text('✦',
                                  style: TextStyle(
                                      fontSize: 25, color: Color(0xFFD6AB37)))),
                          Positioned(
                              right: 14,
                              top: 54,
                              child: Text('✧',
                                  style: TextStyle(
                                      fontSize: 25, color: Color(0xFFD6AB37)))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'ONE CLIP, MORE CONFIDENCE',
                    textAlign: TextAlign.center,
                    style: AppTheme.latin(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: const Color(0xFF9B8063),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    english
                        ? 'One more clip completed!'
                        : 'ฝึกจบอีกหนึ่งคลิปแล้ว!',
                    textAlign: TextAlign.center,
                    style: style(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: ClipColors.brown,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    clip.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppTheme.latin(fontSize: 12, color: ClipColors.muted),
                  ),
                  const SizedBox(height: 23),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: ClipColors.line),
                    ),
                    child: Row(
                      children: [
                        _Stat(
                            value: '$total',
                            label: english ? 'lines' : 'ประโยคที่ฝึก'),
                        const _StatDivider(),
                        _Stat(value: primaryValue, label: primaryLabel),
                        const _StatDivider(),
                        _Stat(
                          value: '${missed.length}',
                          label: english ? 'to review' : 'ควรฝึกอีก',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: ClipColors.greenSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_rounded,
                            color: ClipColors.green, size: 21),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            missed.isEmpty
                                ? (english
                                    ? 'No line to review — great job!'
                                    : 'ไม่มีประโยคที่ต้องฝึกซ้ำ เก่งมาก!')
                                : (english
                                    ? 'Clip complete. Keep practising!'
                                    : 'ฝึกจบแล้ว ลองทบทวนอีกนิดนะ'),
                            style: style(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: ClipColors.green),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (missed.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      english
                          ? 'Lines to practise again'
                          : 'ประโยคที่ควรฝึกอีก',
                      style: style(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: ClipColors.brown,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final s in missed.take(5))
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ClipColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.text,
                              style: AppTheme.latin(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF3B2A20),
                              ),
                            ),
                            if (s.textTh.isNotEmpty)
                              Text(
                                s.textTh,
                                style: AppTheme.thai(
                                  fontSize: 12,
                                  color: ClipColors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                  if (next != null) ...[
                    const SizedBox(height: 22),
                    Text(
                      english ? 'Next clip' : 'คลิปต่อไป',
                      style: style(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ClipColors.brown),
                    ),
                    const SizedBox(height: 10),
                    _NextClipCard(
                      clip: next,
                      english: english,
                      onTap: () {
                        logClipEvent(ref, ClipEvents.summaryNext, {
                          ...clipParams(clip),
                          'mode': mode.name,
                          'next_clip_id': next.id,
                          'next_level': next.level,
                        });
                        final router = GoRouter.of(context);
                        _backToTab(context, ref);
                        // Banana Original (Pro): free users → plans page.
                        router.push(
                          clipNeedsPro(
                            next,
                            ref.read(effectiveSubscriptionProvider).tier,
                          )
                              ? MembershipRoutes.plansFor(proMax: false)
                              : ClipRoutes.clip(next.id, mode: mode.name),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: () => _close(context, ref, 'done'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ClipColors.yellow,
                    foregroundColor: ClipColors.brown,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    english ? 'Back to clips' : 'กลับไปเลือกคลิป',
                    style: style(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _close(BuildContext context, WidgetRef ref, String via) {
    logClipEvent(ref, ClipEvents.summaryClosed, {
      ...clipParams(clip),
      'mode': mode.name,
      'via': via,
      'missed': missed.length,
    });
    _backToTab(context, ref);
  }

  void _backToTab(BuildContext context, WidgetRef ref) {
    ref.invalidate(clipsHomeProvider);
    Navigator.of(context)
      ..pop() // summary
      ..maybePop(); // player
  }

  /// Next clip in the same section that isn't finished yet.
  ClipCard? _nextClip(WidgetRef ref) {
    final home = ref.read(clipsHomeProvider).valueOrNull;
    if (home == null) return null;
    final all = home.allClips;
    final at = all.indexWhere((c) => c.id == clip.id);
    if (at < 0) return null;
    for (var i = 1; i < all.length; i++) {
      final c = all[(at + i) % all.length];
      if (c.id != clip.id && !c.progress.any((p) => p.completed)) return c;
    }
    return null;
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: AppTheme.latin(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              color: ClipColors.brown,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTheme.thai(fontSize: 11, color: ClipColors.muted),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 42, color: ClipColors.line);
}

class _NextClipCard extends StatelessWidget {
  const _NextClipCard(
      {required this.clip, required this.english, required this.onTap});

  final ClipCard clip;
  final bool english;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 92,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: ClipColors.line),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(14)),
                child: SizedBox(
                  width: 95,
                  height: 90,
                  child: clip.thumbnailUrl.isEmpty
                      ? const ColoredBox(
                          color: ClipColors.yellowSoft,
                          child: Icon(Icons.play_circle_outline_rounded,
                              color: ClipColors.brown))
                      : Image.network(
                          clip.thumbnailUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) =>
                              const ColoredBox(
                                  color: ClipColors.yellowSoft,
                                  child: Icon(Icons.play_circle_outline_rounded,
                                      color: ClipColors.brown)),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipLevelPill(clip.level),
                    const SizedBox(height: 5),
                    Text(
                      clip.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.latin(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: ClipColors.brown),
                    ),
                    if (clip.titleTh.isNotEmpty && !english)
                      Text(clip.titleTh,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.thai(
                              fontSize: 10, color: ClipColors.muted)),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 9),
                child: Icon(Icons.chevron_right_rounded,
                    size: 20, color: ClipColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keeps result audio tied to this route, so rebuilds do not replay it.
class _ResultBgm extends StatefulWidget {
  const _ResultBgm();

  @override
  State<_ResultBgm> createState() => _ResultBgmState();
}

class _ResultBgmState extends State<_ResultBgm> {
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_play());
    });
  }

  Future<void> _play() async {
    try {
      await _player.setReleaseMode(ReleaseMode.release);
      if (!mounted) return;
      await _player.play(AssetSource('audio/intro_result_bgm.mp3'),
          volume: 0.85);
    } catch (error) {
      debugPrint('Clip result BGM failed: $error');
    }
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
