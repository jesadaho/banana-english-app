import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat_room/presentation/widgets/audio_waveform.dart';

/// Listen Up scene: background, round NPC profile, sound wave, and replay.
class ListenUpStage extends StatelessWidget {
  const ListenUpStage({
    super.key,
    required this.speaker,
    required this.speaking,
    required this.english,
    required this.onReplay,
    this.loading = false,
  });

  /// Audio is being fetched / synthesised (before it starts playing).
  final bool loading;

  static const backgroundAsset = 'assets/images/listen_up/game_bg.jpg';
  static const _accent = Color(0xFF9B6BF2);

  /// Drop `npc_<name>.webp` (e.g. `npc_teacher_bee.webp`) here to replace the emoji.
  static String npcAsset(String speaker) =>
      'assets/images/listen_up/npc_${(_assetAlias[speaker] ?? speaker).toLowerCase().replaceAll(' ', '_')}.webp';

  /// Conversation speaker names whose picture file is named differently.
  static const _assetAlias = {'John': 'Teacher John', 'Bogy': 'Bogey'};

  static const _emojiBySpeaker = {
    'May': '👧',
    'Max': '👦',
    'Mali': '👩',
    'Capy': '🦫',
    'Teacher Bee': '🐝',
    'Teacher John': '👨‍🏫',
    'John': '👨‍🏫',
    'Minnie': '👩‍🏫',
    'Teacher Torto': '🐢',
    'DJ Coco': '🎧',
    'Driver Uncle Somchai': '🚌',
  };

  final String? speaker;
  final bool speaking;
  final bool english;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final name = speaker;
    final label = name == 'John'
        ? 'Teacher John'
        : name ?? (english ? 'Announcement' : 'ประกาศ');
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          backgroundAsset,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (_, __, ___) => const ColoredBox(color: _accent),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _NpcAvatar(
                  asset: name == null ? null : npcAsset(name),
                  emoji: _emojiBySpeaker[name] ?? '📢',
                  speaking: speaking,
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: (name == null && !english
                        ? AppTheme.thai
                        : AppTheme.latin)(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 48,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: speaking
                          ? const SizedBox(
                              key: ValueKey('speaking'),
                              width: 160,
                              height: 36,
                              child: AudioWaveform(
                                barCount: 16,
                                color: AppColors.white,
                              ),
                            )
                          : loading
                              ? _LoadingPill(
                                  key: const ValueKey('loading'),
                                  english: english,
                                )
                              : _ReplayButton(
                                  key: const ValueKey('replay'),
                                  english: english,
                                  onTap: onReplay,
                                ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NpcAvatar extends StatelessWidget {
  const _NpcAvatar({
    required this.asset,
    required this.emoji,
    required this.speaking,
  });

  final String? asset;
  final String emoji;
  final bool speaking;

  static const _size = 104.0;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(emoji, style: AppTheme.emoji(52)),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.white,
        border: Border.all(
          color: speaking ? AppColors.bananaYellow : AppColors.white,
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: asset == null
            ? fallback
            : Image.asset(
                asset!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

/// Before the clip starts: three dots pulsing in turn + "loading".
class _LoadingPill extends StatefulWidget {
  const _LoadingPill({super.key, required this.english});

  final bool english;

  @override
  State<_LoadingPill> createState() => _LoadingPillState();
}

class _LoadingPillState extends State<_LoadingPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.english ? 'Loading audio' : 'กำลังโหลดเสียง',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Opacity(
                      opacity: 0.3 +
                          0.7 *
                              (1 - ((_c.value * 3 - i) % 3).clamp(0.0, 1.0)),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: ListenUpStage._accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              widget.english ? 'Loading audio' : 'กำลังโหลดเสียง',
              style: (widget.english ? AppTheme.latin : AppTheme.thai)(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplayButton extends StatelessWidget {
  const _ReplayButton({super.key, required this.english, required this.onTap});

  final bool english;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: AppColors.white.withValues(alpha: enabled ? 1 : 0.7),
      shape: const StadiumBorder(),
      elevation: enabled ? 2 : 0,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.replay_rounded,
                size: 20,
                color: ListenUpStage._accent,
              ),
              const SizedBox(width: 4),
              Text(
                english ? 'Play again' : 'เล่นอีกครั้ง',
                style: (english ? AppTheme.latin : AppTheme.thai)(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
