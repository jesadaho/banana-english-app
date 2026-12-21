import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ads/rewarded_banana_ads.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Watch a rewarded ad for 1 banana. Shown only for ads arm B with watches left.
/// [soft] is the warm-tinted variant used inside the banana sheets.
class RewardedBananaCard extends ConsumerStatefulWidget {
  const RewardedBananaCard({super.key, this.soft = false});

  final bool soft;

  @override
  ConsumerState<RewardedBananaCard> createState() => _RewardedBananaCardState();
}

class _RewardedBananaCardState extends ConsumerState<RewardedBananaCard> {
  bool _busy = false;

  Future<void> _watch() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final earned = await RewardedBananaAds.show();
      if (!mounted) return;
      if (!earned) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ยังเปิดโฆษณาไม่ได้ ลองใหม่นะ')),
        );
        return;
      }
      await ref.read(userRepositoryProvider).claimRewardedAd();
      ref.invalidate(userProfileProvider);
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      final english =
          ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(english ? '+1 banana — enjoy!' : 'ได้กล้วย +1 แล้ว!'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ยังรับกล้วยจากโฆษณาไม่ได้ ลองใหม่นะ')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final remaining = profile?.rewardedAdsRemaining ?? 0;
    if (profile?.adsBananaArm != 'B' || remaining <= 0) {
      return const SizedBox.shrink();
    }
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    TextStyle style({
      required double size,
      FontWeight weight = FontWeight.w600,
      Color color = _ink,
    }) =>
        english
            ? AppTheme.latin(fontSize: size, fontWeight: weight, color: color)
            : AppTheme.thai(fontSize: size, fontWeight: weight, color: color);
    final title = english ? 'Watch a short ad' : 'ดูโฆษณาสั้นๆ';
    final left = remaining > 2
        ? (english ? 'No daily limit' : 'ดูได้ไม่จำกัด')
        : (english ? '$remaining left today' : 'เหลือ $remaining ครั้งวันนี้');
    final radius = BorderRadius.circular(18);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: widget.soft ? const Color(0xFFFFF3D2) : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: Color(0xFFF3D98A), width: 1.5),
        ),
        child: InkWell(
          key: const ValueKey('rewarded_banana_card'),
          onTap: _busy ? null : () => unawaited(_watch()),
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/ui_v2/ad_banana.webp',
                  width: 52,
                  height: 52,
                  errorBuilder: (_, __, ___) => SizedBox(
                    width: 52,
                    child: Center(
                      child: Text('🍌', style: AppTheme.emoji(30)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: style(size: 16, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        left,
                        style: style(size: 13, color: const Color(0xFF8A7A6E)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Reads as the button: what you get for watching.
                Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD43B),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFD9A400), offset: Offset(0, 3)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_busy)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: _ink,
                          ),
                        )
                      else ...[
                        const Icon(
                          Icons.play_arrow_rounded,
                          size: 20,
                          color: _ink,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '+1',
                          style: AppTheme.latin(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Image.asset(
                          'assets/images/ui_v2/banana_icon.webp',
                          width: 20,
                          height: 20,
                          errorBuilder: (_, __, ___) =>
                              Text('🍌', style: AppTheme.emoji(15)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _ink = Color(0xFF2E211B);
