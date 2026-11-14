import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Seed stays off the percentile chip; Seed+ and up can show Top X%.
bool showsPlacementRank(String? band) {
  final trimmed = band?.trim() ?? '';
  return trimmed.isNotEmpty && trimmed != 'Seed';
}

/// Refetches whenever a new Placement Test result lands on the profile.
final placementBetterThanPercentProvider = FutureProvider<int?>((ref) async {
  final (band, _) = ref.watch(
    userProfileProvider.select(
      (p) => (
        p.valueOrNull?.placementPublicResult,
        p.valueOrNull?.placementRetestNextDateKey,
      ),
    ),
  );
  if (!showsPlacementRank(band)) return null;
  // Errors stay errors (chip hidden) so the next refresh refetches instead of
  // holding a cached null.
  return ref.read(userRepositoryProvider).getPlacementBetterThanPercent();
});

/// Straight from the API, for the result screen right after a test finishes
/// (the profile may not carry the new band yet).
final latestPlacementBetterThanPercentProvider =
    FutureProvider.autoDispose<int?>((ref) async {
  try {
    return await ref
        .read(userRepositoryProvider)
        .getPlacementBetterThanPercent();
  } catch (_) {
    return null;
  }
});

/// "Top X%" pill under the level badge; tap explains the percentile.
class PlacementRankChip extends ConsumerWidget {
  const PlacementRankChip({
    super.key,
    required this.locale,
    this.compact = false,
  });

  final ContentLocale locale;
  final bool compact;

  static const _inkBrown = Color(0xFF5D4037);
  static const _fill = Color(0xFFFAEA96);
  static const _halo = Color(0xFFFBEEA8);
  static const _trophyBrown = Color(0xFF3F2C1F);
  static const _ink = Color(0xFF231810);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final betterThan =
        ref.watch(placementBetterThanPercentProvider).valueOrNull;
    if (betterThan == null) return const SizedBox.shrink();
    final top = (100 - betterThan).clamp(1, 100);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          const BoxShadow(color: _halo, spreadRadius: 2),
          BoxShadow(
            color: _trophyBrown.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: _fill,
        shape: const StadiumBorder(
          side: BorderSide(color: Colors.white, width: 1.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            AppHaptics.selection();
            showPlacementRankDialog(
              context,
              locale: locale,
              betterThanPercent: betterThan,
              topPercent: top,
            );
          },
          child: SizedBox(
            height: compact ? 24 : 26,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    size: compact ? 16 : 17,
                    color: _trophyBrown,
                  ),
                  SizedBox(width: compact ? 4 : 5),
                  Text(
                    ContentLocaleResolver.placementTopPercent(top),
                    style: AppTheme.latin(
                      fontSize: compact ? 13 : 14,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showPlacementRankDialog(
  BuildContext context, {
  required ContentLocale locale,
  required int betterThanPercent,
  required int topPercent,
}) {
  final en = ContentLocaleResolver.isEnglish(locale);
  final bodyStyle = en ? AppTheme.latin : AppTheme.thai;
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: const Color(0xFFFFF6E0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.bananaYellow,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 32,
                color: PlacementRankChip._inkBrown,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              ContentLocaleResolver.placementTopPercent(topPercent),
              style: AppTheme.latin(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: PlacementRankChip._inkBrown,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ContentLocaleResolver.placementBetterThanBody(
                locale,
                betterThanPercent,
              ),
              textAlign: TextAlign.center,
              style: bodyStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: PlacementRankChip._inkBrown,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.bananaYellow,
                  foregroundColor: PlacementRankChip._inkBrown,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  ContentLocaleResolver.okLabel(locale),
                  style: bodyStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: PlacementRankChip._inkBrown,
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
