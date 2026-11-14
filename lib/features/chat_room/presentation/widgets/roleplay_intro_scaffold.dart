import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../domain/entities/entities.dart';
import '../../domain/roleplay_npc_avatars.dart';

/// Colors from the Roleplay Intro / ROLEPLAY tag mockups.
class RoleplayColors {
  static const purple = Color(0xFF582CA1);
  static const purpleSoft = Color(0xFFF3E8FF);
  static const headerBg = Color(0xFFF5F0FF);
  static const arrow = Color(0xFF7C5CBF);
}

/// True on the listen-only beat right before roleplay starts.
///
/// Explore City sends [roleplayIntro]; Around Town Shopping/Restaurant/Coffee/
/// Transport often send teacher bridge text only — still use the purple CTA.
bool isRoleplayStartContinueTurn({
  required RoleplayIntroPrompt? roleplayIntro,
  required bool expectsUserSpeech,
  required String? aiText,
}) {
  if (roleplayIntro != null) return true;
  if (expectsUserSpeech) return false;
  final raw = aiText?.trim() ?? '';
  if (raw.isEmpty) return false;
  if (raw.contains('ต่อไปครูพี่บีจะเป็น')) return true;
  if (raw.contains('คราวนี้ลองคุยกับพนักงาน')) return true;
  if (raw.contains('พร้อม Roleplay')) return true;
  if (raw.contains('พร้อมแล้ว แตะเพื่อเริ่ม')) return true;
  final lower = raw.toLowerCase();
  if (lower.contains("next i'll be the") ||
      lower.contains('next i will be the')) {
    return true;
  }
  if (lower.contains("let's talk to the ticket seller")) return true;
  if (lower.contains("tap when you're ready")) return true;
  return false;
}

/// Solid purple ROLEPLAY pill (white icon + label) used on roleplay cards.
class RoleplayHeaderPill extends StatelessWidget {
  const RoleplayHeaderPill({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: RoleplayColors.purple,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.theater_comedy_rounded,
            size: compact ? 14 : 16,
            color: AppColors.white,
          ),
          const SizedBox(width: 6),
          Text(
            'ROLEPLAY',
            style: AppTheme.latin(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

/// Roleplay Intro card — NPC emoji + learner avatar; tap Continue to start.
class RoleplayIntroScaffold extends ConsumerWidget {
  const RoleplayIntroScaffold({
    super.key,
    required this.prompt,
  });

  final RoleplayIntroPrompt prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userLabel = prompt.userLabel?.trim().isNotEmpty == true
        ? prompt.userLabel!.trim()
        : 'คุณ';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: RoleplayColors.purpleSoft),
        boxShadow: [
          BoxShadow(
            color: RoleplayColors.purple.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            color: RoleplayColors.headerBg,
            child: Column(
              children: [
                const RoleplayHeaderPill(),
                const SizedBox(height: 8),
                Text(
                  prompt.subtitle,
                  textAlign: TextAlign.center,
                  style: AppTheme.thai(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.charcoal.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoleplayParty(
                  avatar: const UserAvatar(size: 72, borderWidth: 2),
                  label: userLabel,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: Icon(
                    Icons.sync_alt_rounded,
                    size: 28,
                    color: RoleplayColors.arrow,
                  ),
                ),
                _RoleplayParty(
                  avatar: RoleplayNpcAvatar(
                    emoji: prompt.npcEmoji,
                    name: prompt.npcName,
                    label: prompt.npcLabel,
                    size: 72,
                  ),
                  label: prompt.npcLabel,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleplayParty extends StatelessWidget {
  const _RoleplayParty({
    required this.avatar,
    required this.label,
    this.labelSize = 13,
    this.labelGap = 8,
    this.footer,
  });

  final Widget avatar;
  final String label;
  final double labelSize;
  final double labelGap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final showLabel = label.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        if (showLabel) ...[
          SizedBox(height: labelGap),
          Text(
            label,
            style: AppTheme.thai(
              fontSize: labelSize,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
        ],
        if (footer != null) ...[
          SizedBox(height: showLabel ? 4 : 4),
          footer!,
        ],
      ],
    );
  }
}

/// Roleplay hero card — stacked by default; flat banner only when height is tight.
class RoleplayHeroCard extends ConsumerWidget {
  const RoleplayHeroCard({
    super.key,
    required this.npcEmoji,
    required this.npcLabel,
    this.npcName,
    this.userLabel = 'คุณ',
    this.subtitle,
    this.objective,
    this.isNpcSpeaking = false,
    this.isPreparingTts = false,
    this.compact = false,
    this.ultraCompact = false,
  });

  final String npcEmoji;
  final String npcLabel;
  final String? npcName;
  final String userLabel;

  /// Soft Thai line under the pill (e.g. intro "คุณกำลังคุยกับคนท้องถิ่น").
  final String? subtitle;

  /// Mission objective shown with a target icon.
  final String? objective;

  final bool isNpcSpeaking;
  final bool isPreparingTts;

  /// Short scene → flat horizontal banner.
  final bool compact;

  /// Very short scene → flat banner without objective.
  final bool ultraCompact;

  factory RoleplayHeroCard.fromIntro(
    RoleplayIntroPrompt prompt, {
    String? objective,
  }) {
    return RoleplayHeroCard(
      npcEmoji: prompt.npcEmoji,
      npcLabel: prompt.npcLabel,
      npcName: prompt.npcName,
      userLabel: prompt.userLabel?.trim().isNotEmpty == true
          ? prompt.userLabel!.trim()
          : 'คุณ',
      subtitle: prompt.subtitle,
      objective: objective,
    );
  }

  factory RoleplayHeroCard.fromNpc(
    RoleplayNpcPrompt npc, {
    bool isNpcSpeaking = false,
    bool isPreparingTts = false,
    bool compact = false,
    bool ultraCompact = false,
  }) {
    return RoleplayHeroCard(
      npcEmoji: npc.emoji,
      npcLabel: npc.name,
      npcName: npc.name,
      userLabel: 'คุณ',
      objective: npc.objective,
      isNpcSpeaking: isNpcSpeaking,
      isPreparingTts: isPreparingTts,
      compact: compact,
      ultraCompact: ultraCompact,
    );
  }

  static String? _cleanObjective(String? raw) {
    final t = raw?.trim();
    if (t == null || t.isEmpty) return null;
    final cleaned = t.replaceFirst(RegExp(r'^🎯\s*'), '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final useFlat = compact || ultraCompact;
    if (useFlat) {
      return _buildFlatBanner(
        objectiveText: _cleanObjective(objective),
        showNpcSpeaking: isNpcSpeaking || isPreparingTts,
      );
    }
    return _buildStackedCard(
      subtitleText: subtitle?.trim(),
      objectiveText: _cleanObjective(objective),
      showNpcSpeaking: isNpcSpeaking || isPreparingTts,
    );
  }

  /// Original design: ROLEPLAY → objective → คุณ ↔ NPC (centered column).
  Widget _buildStackedCard({
    required String? subtitleText,
    required String? objectiveText,
    required bool showNpcSpeaking,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RoleplayColors.purpleSoft),
        boxShadow: [
          BoxShadow(
            color: RoleplayColors.purple.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RoleplayHeaderPill(),
          if (subtitleText != null && subtitleText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              subtitleText,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.thai(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.charcoal.withValues(alpha: 0.72),
              ),
            ),
          ],
          if (objectiveText != null) ...[
            const SizedBox(height: 10),
            _RoleplayMissionRow(text: objectiveText),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RoleplayParty(
                avatar: const UserAvatar(size: 52, borderWidth: 2),
                label: userLabel,
                labelSize: 12,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.sync_alt_rounded,
                  size: 22,
                  color: RoleplayColors.arrow,
                ),
              ),
              _RoleplayParty(
                avatar: RoleplayNpcAvatar(
                  emoji: npcEmoji,
                  name: npcName ?? npcLabel,
                  label: npcLabel,
                  size: 52,
                ),
                label: npcLabel,
                labelSize: 12,
                footer: showNpcSpeaking
                    ? _NpcSpeakingUnderAvatar(
                        isPreparingTts: isPreparingTts,
                      )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Short height only: ROLEPLAY + objective | คุณ ↔ NPC.
  Widget _buildFlatBanner({
    required String? objectiveText,
    required bool showNpcSpeaking,
  }) {
    final avatarSize = ultraCompact ? 34.0 : 38.0;
    final labelSize = ultraCompact ? 10.0 : 11.0;
    final hPad = ultraCompact ? 10.0 : 12.0;
    final vPad = ultraCompact ? 8.0 : 9.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      constraints: const BoxConstraints(maxWidth: 440),
      padding: EdgeInsets.fromLTRB(hPad, vPad, hPad, vPad),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RoleplayColors.purpleSoft),
        boxShadow: [
          BoxShadow(
            color: RoleplayColors.purple.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const RoleplayHeaderPill(compact: true),
                if (!ultraCompact && objectiveText != null) ...[
                  const SizedBox(height: 6),
                  _RoleplayMissionRow(
                    text: objectiveText,
                    compact: true,
                    alignStart: true,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RoleplayParty(
                avatar: UserAvatar(size: avatarSize, borderWidth: 1.5),
                label: userLabel,
                labelSize: labelSize,
                labelGap: 4,
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: 5,
                  right: 5,
                  top: avatarSize * 0.28,
                ),
                child: Icon(
                  Icons.sync_alt_rounded,
                  size: 15,
                  color: RoleplayColors.arrow,
                ),
              ),
              _RoleplayParty(
                avatar: RoleplayNpcAvatar(
                  emoji: npcEmoji,
                  name: npcName ?? npcLabel,
                  label: npcLabel,
                  size: avatarSize,
                ),
                label: npcLabel,
                labelSize: labelSize,
                labelGap: 4,
                footer: showNpcSpeaking
                    ? _NpcSpeakingUnderAvatar(
                        isPreparingTts: isPreparingTts,
                        compact: true,
                      )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact speaking cue under the NPC avatar on the hero card.
class _NpcSpeakingUnderAvatar extends StatelessWidget {
  const _NpcSpeakingUnderAvatar({
    required this.isPreparingTts,
    this.compact = false,
  });

  final bool isPreparingTts;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isPreparingTts
              ? Icons.hourglass_top_rounded
              : Icons.volume_up_rounded,
          size: compact ? 12 : 14,
          color: RoleplayColors.arrow,
        ),
        const SizedBox(width: 4),
        Text(
          isPreparingTts ? 'กำลังเตรียม...' : 'กำลังพูด...',
          style: AppTheme.thai(
            fontSize: compact ? 10 : 11,
            fontWeight: FontWeight.w700,
            color: RoleplayColors.arrow,
          ),
        ),
      ],
    );
  }
}

class _RoleplayMissionRow extends StatelessWidget {
  const _RoleplayMissionRow({
    required this.text,
    this.compact = false,
    this.alignStart = false,
  });

  final String text;
  final bool compact;
  final bool alignStart;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment:
          alignStart ? MainAxisAlignment.start : MainAxisAlignment.center,
      children: [
        Text('🎯', style: AppTheme.emoji(compact ? 13 : 18)),
        SizedBox(width: compact ? 5 : 8),
        Flexible(
          child: Text(
            text,
            textAlign: alignStart ? TextAlign.start : TextAlign.center,
            maxLines: compact ? 2 : 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.latin(
              fontSize: compact ? 12 : 14,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

/// Circular NPC avatar — person emoji (not prop icons / 3D faces).
class RoleplayNpcAvatar extends StatelessWidget {
  const RoleplayNpcAvatar({
    super.key,
    required this.emoji,
    this.name,
    this.label,
    this.size = 40,
  });

  final String emoji;
  final String? name;
  final String? label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final person = RoleplayNpcAvatars.personEmojiFor(
      name: name,
      label: label,
      emoji: emoji,
    );
    return _NpcEmojiAvatar(
      emoji: person,
      size: size,
      emojiScale: size >= 52 ? 0.72 : 0.58,
    );
  }
}

/// Circular emoji avatar for NPC chrome.
class _NpcEmojiAvatar extends StatelessWidget {
  const _NpcEmojiAvatar({
    required this.emoji,
    required this.size,
    this.emojiScale = 0.48,
  });

  final String emoji;
  final double size;

  /// Fraction of [size] used for the emoji glyph.
  final double emojiScale;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: RoleplayColors.purpleSoft,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: AppTheme.emoji(size * emojiScale)),
    );
  }
}
