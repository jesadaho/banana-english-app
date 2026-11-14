import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/achievement_rewards.dart';
import '../../../../domain/entities/entities.dart';

void showRewardsCollectionSheet(BuildContext context, ContentLocale locale) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _RewardsCollectionSheet(locale: locale),
  );
}

/// Pill button for the Journey hero card that opens the collection popup.
class RewardsCollectionButton extends ConsumerWidget {
  const RewardsCollectionButton({
    super.key,
    required this.locale,
    this.compact = false,
  });

  final ContentLocale locale;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final owned = ref.watch(outfitsProvider).valueOrNull?.ownedCount;

    return GestureDetector(
      onTap: () => showRewardsCollectionSheet(context, locale),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 5 : 6,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEEC2),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.card_giftcard_rounded,
              size: compact ? 15 : 16,
              color: AppColors.journeyProgress,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                owned == null
                    ? ContentLocaleResolver.rewardsCollectionShort(locale)
                    : '${ContentLocaleResolver.rewardsCollectionShort(locale)}'
                        ' ($owned)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle(
                  fontSize: compact ? 12 : 13,
                  fontWeight: AppTheme.collectionWeight,
                  color: AppColors.charcoal,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: compact ? 16 : 18,
              color: AppColors.charcoal,
            ),
          ],
        ),
      ),
    );
  }
}

class _RewardsCollectionSheet extends ConsumerWidget {
  const _RewardsCollectionSheet({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(outfitsProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(
                    Icons.card_giftcard_rounded,
                    size: 22,
                    color: AppColors.achievementSpeaking,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.rewardsCollectionTitle(locale),
                      style: textStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.headingBrown,
                      ),
                    ),
                  ),
                  if (async.valueOrNull != null)
                    Text(
                      '${async.value!.ownedCount}/${async.value!.totalCount}',
                      style: textStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedGray,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Flexible(
                child: async.when(
                  loading: () => const LoadingShimmer(height: 140),
                  error: (_, __) => Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(outfitsProvider),
                      child: Text(ContentLocaleResolver.retryLabel(locale)),
                    ),
                  ),
                  data: (collection) => SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: collection.items.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.74,
                          ),
                          itemBuilder: (context, index) => _OutfitTile(
                            item: collection.items[index],
                            locale: locale,
                          ),
                        ),
                        if (collection.ownedCount == 0) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            ContentLocaleResolver.rewardsCollectionEmpty(
                              locale,
                            ),
                            style: textStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedGray,
                            ),
                          ),
                        ],
                      ],
                    ),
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

class _OutfitTile extends StatelessWidget {
  const _OutfitTile({required this.item, required this.locale});

  final OutfitItem item;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final owned = item.isOwned;
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final name = en ? item.nameEn : item.nameTh;
    final asset = owned ? outfitAssetFor(item.iconKey) : null;

    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEAEAEA)),
            ),
            child: !owned
                ? null
                : asset == null
                    ? const Icon(
                        Icons.checkroom_rounded,
                        size: 26,
                        color: AppColors.achievementSpeaking,
                      )
                    : Image.asset(asset, fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          owned ? name : '',
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.charcoal,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}
