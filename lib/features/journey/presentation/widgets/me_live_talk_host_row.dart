import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../live_talk/domain/live_talk_room.dart';
import '../../../live_talk/live_talk_access.dart';
import '../../../live_talk/presentation/live_talk_cards.dart';
import '../../../live_talk/presentation/live_talk_create_sheet.dart';
import '../../../live_talk/presentation/live_talk_host_badge.dart';

class MeLiveTalkHostRow extends ConsumerWidget {
  const MeLiveTalkHostRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!liveTalkVisible(ref.watch(featureFlagsProvider).valueOrNull)) {
      return const SizedBox.shrink();
    }

    final profile = ref.watch(userProfileProvider).valueOrNull;
    final level = LiveTalkHostLevel.parse(profile?.liveTalkHostLevel);
    final role = switch (level) {
      LiveTalkHostLevel.none => null,
      LiveTalkHostLevel.trainee => 'Host Trainee',
      LiveTalkHostLevel.host => 'Host',
      LiveTalkHostLevel.official => 'Official Host',
    };
    if (role == null) return const SizedBox.shrink();

    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final labelStyle = english ? AppTheme.latin : AppTheme.thai;
    final canCreate =
        level != LiveTalkHostLevel.trainee && liveTalkCanCreate(profile);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            children: [
              ExcludeSemantics(child: HostLevelDot(level: level, size: 34)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ContentLocaleResolver.liveTalkSectionTitle(locale),
                      style: AppTheme.latin(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.headingBrown,
                      ),
                    ),
                    Text(
                      role,
                      style: AppTheme.latin(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (canCreate) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => showLiveTalkCreateSheet(context),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFEEE8FF),
                    foregroundColor: LiveTalkColors.purpleDeep,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                    textStyle: labelStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(english ? 'Create room' : 'สร้างห้อง'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
