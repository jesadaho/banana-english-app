import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../mission_intro/mission_start.dart';

class WarmupIntroScreen extends ConsumerStatefulWidget {
  const WarmupIntroScreen({
    super.key,
    required this.simulationId,
    this.isDailyMission = false,
  });

  final String simulationId;
  final bool isDailyMission;

  @override
  ConsumerState<WarmupIntroScreen> createState() => _WarmupIntroScreenState();
}

class _WarmupIntroScreenState extends ConsumerState<WarmupIntroScreen> {
  bool _dontAskAgain = false;

  Future<void> _skip() async {
    if (_dontAskAgain) {
      await ref
          .read(sharedPreferencesProvider)
          .setBool(AppConstants.skipWarmupIntroKey, true);
    }
    if (!mounted) return;
    try {
      await openCutsceneOrMission(
        context: context,
        ref: ref,
        simulationId: widget.simulationId,
        isDailyMission: widget.isDailyMission,
        replaceRoute: true,
      );
    } catch (e) {
      if (!mounted) return;
      showMissionStartError(context, ref, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/warmup_intro_hero.webp',
                      width: 200,
                      height: 200,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      isEn
                          ? 'Warm up pronunciation first?'
                          : 'ซ้อมออกเสียงก่อนเริ่มไหม?',
                      textAlign: TextAlign.center,
                      style: StandaloneFlowTypography.title(english: isEn),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      isEn
                          ? 'Practice a few mission words before you start speaking.'
                          : 'ซ้อมคำสำคัญในภารกิจสักหน่อยก่อนเริ่มพูดจริง',
                      textAlign: TextAlign.center,
                      style: StandaloneFlowTypography.subtitle(english: isEn),
                    ),
                  ],
                ),
              ),
              PrimaryButton(
                label: isEn ? 'Start' : 'เริ่ม',
                onPressed: () {
                  final daily = widget.isDailyMission ? '&daily=1' : '';
                  context.push(
                    '/mission/${widget.simulationId}/vocab-drill?mode=warmup$daily',
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: _skip,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.landingBrown,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    isEn ? 'Skip' : 'ข้าม',
                    style: StandaloneFlowTypography.secondaryButton(
                      english: isEn,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              InkWell(
                onTap: () => setState(() => _dontAskAgain = !_dontAskAgain),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _dontAskAgain,
                          onChanged: (value) {
                            setState(() => _dontAskAgain = value ?? false);
                          },
                          activeColor: AppColors.landingBrown,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        isEn ? "Don't ask again" : 'ไม่ต้องถามอีก',
                        style: StandaloneFlowTypography.captionAction(
                          english: isEn,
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
    );
  }
}
