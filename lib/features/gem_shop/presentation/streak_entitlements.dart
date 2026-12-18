import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart';
import '../domain/gem_shop_catalog.dart';
import 'gem_shop_confirm_sheet.dart';

const _streakIcon = 'assets/images/home/streak_icon.webp';
const _border = Color(0xFFECE4DA);

int _count(UserProfile profile, GemShopItem item) =>
    item.kind == GemShopItemKind.streakShield
        ? profile.streakShieldCount
        : profile.streakRevivalCount;

class StreakEntitlementSummary extends ConsumerWidget {
  const StreakEntitlementSummary({super.key, required this.onOpen});

  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    if (profile == null) return const SizedBox.shrink();

    final english = ContentLocaleResolver.isEnglish(
      ref.watch(contentLocaleProvider),
    );
    final text = english ? AppTheme.latin : AppTheme.thai;
    final days = profile.streakDays;
    final title = english ? 'Streak · $days d' : 'Streak $days วัน';
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: _border),
    );
    return Material(
      color: Colors.white,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onOpen(days),
        child: Padding(
          // Same frame as the Me rows below (community / membership).
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                height: 32,
                child: Center(
                  child: Image.asset(_streakIcon, width: 24, height: 26),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingBrown,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              for (final item in GemShopCatalog.streakItems) ...[
                _StreakCount(item: item, count: _count(profile, item)),
                const SizedBox(width: 4),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.headingBrown,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakCount extends StatelessWidget {
  const _StreakCount({required this.item, required this.count});

  final GemShopItem item;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${item.nameEn}: $count',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFF7F3EC),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(item.assetPath!, width: 18, height: 18),
              const SizedBox(width: 3),
              Text(
                '$count',
                style: AppTheme.latin(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.headingBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StreakEntitlementDetails extends ConsumerWidget {
  const StreakEntitlementDetails({super.key, required this.onShop});

  final VoidCallback onShop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    if (profile == null) return const SizedBox.shrink();

    final english = ContentLocaleResolver.isEnglish(
      ref.watch(contentLocaleProvider),
    );
    final text = english ? AppTheme.latin : AppTheme.thai;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          english ? 'Streak care' : 'สิทธิ์ดูแลสตรีค',
          style: text(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.headingBrown,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in GemShopCatalog.streakItems)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: _border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  GemShopItemArt(item: item, size: 42),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name(english: english),
                          style: text(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          item.description(english: english),
                          style: text(
                            fontSize: 12,
                            color: const Color(0xFF75645C),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        english
                            ? '${_count(profile, item)} left'
                            : '${_count(profile, item)} สิทธิ์',
                        style: text(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF15527D),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Center(
          child: TextButton(
            onPressed: onShop,
            child: Text(english ? 'Go to Gem Shop' : 'ไปที่ Gem Shop'),
          ),
        ),
      ],
    );
  }
}
