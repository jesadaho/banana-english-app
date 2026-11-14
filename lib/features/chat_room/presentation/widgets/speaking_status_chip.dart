import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import 'audio_waveform.dart';
import 'tts_loading_indicator.dart';

class SpeakingStatusChip extends StatelessWidget {
  const SpeakingStatusChip({
    super.key,
    required this.isSpeaking,
    required this.isPreparingTts,
  });

  static const _scale = 0.7;

  final bool isSpeaking;
  final bool isPreparingTts;

  @override
  Widget build(BuildContext context) {
    final label = isPreparingTts ? 'กำลังเตรียมเสียง...' : 'กำลังพูด...';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg * _scale,
        vertical: AppSpacing.sm * _scale,
      ),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14 * _scale),
        border: Border.all(
          color: AppColors.bananaYellow.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 8 * _scale,
            offset: Offset(0, 2 * _scale),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPreparingTts
                ? Icons.hourglass_top_rounded
                : Icons.volume_up_rounded,
            size: 18 * _scale,
            color: AppColors.landingBrown,
          ),
          SizedBox(width: AppSpacing.sm * _scale),
          if (isPreparingTts)
            TtsLoadingIndicator(barCount: 3, maxHeight: 10 * _scale)
          else
            SizedBox(
              width: 72,
              height: 22,
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
                child: AudioWaveform(barCount: 8),
              ),
            ),
          SizedBox(width: AppSpacing.sm * _scale),
          Text(
            label,
            style: AppTheme.thai(
              fontSize: 13 * _scale,
              fontWeight: FontWeight.w600,
              color: AppColors.landingBrown,
            ),
          ),
        ],
      ),
    );
  }
}
