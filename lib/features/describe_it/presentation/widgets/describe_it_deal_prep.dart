import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/app_error_reporter.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/describe_it_deal_prep.dart';
import '../../data/describe_it_providers.dart';
import 'describe_it_prompt_card.dart';

/// Shuffles a See & Say deal and downloads every scene before Start, so
/// cards never pop in mid-game. Start must stay disabled until [dealPrepDone].
mixin DescribeItDealPrep<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  int dealPrepLoaded = 0;
  int dealPrepTotal = 0;
  bool dealPrepDone = false;
  bool dealPrepFailed = false;

  Future<void> prepareDescribeItDeal(String poolId) async {
    setState(() {
      dealPrepLoaded = 0;
      dealPrepTotal = 0;
      dealPrepDone = false;
      dealPrepFailed = false;
    });
    try {
      final items = shuffleDescribeItDeal(
        await ref.read(describeItRepositoryProvider).fetchDeal(poolId),
      );
      if (!mounted) return;
      if (items.isEmpty) throw StateError('Empty See & Say deal');
      setState(() => dealPrepTotal = items.length);
      final results = await Future.wait(
        items.map((item) async {
          final ok = await DescribeItSceneImage.prefetch(item.imageUrl) ||
              await DescribeItSceneImage.prefetch(item.imageUrl);
          if (mounted) setState(() => dealPrepLoaded++);
          return ok;
        }),
      );
      if (!mounted) return;
      if (results.contains(false)) throw StateError('Scene download failed');
      ref.read(describeItPreparedDealProvider(poolId).notifier).state = items;
      setState(() => dealPrepDone = true);
    } catch (_) {
      if (!mounted) return;
      final en =
          ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
      AppErrorReporter.shown(
        'describe_it',
        message: en ? 'Could not load the pictures.' : 'โหลดรูปไม่สำเร็จ',
      );
      setState(() => dealPrepFailed = true);
    }
  }
}

class DescribeItDealPrepProgress extends StatelessWidget {
  const DescribeItDealPrepProgress({
    super.key,
    required this.loaded,
    required this.total,
    required this.failed,
    required this.english,
    required this.onRetry,
  });

  final int loaded;
  final int total;
  final bool failed;
  final bool english;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    if (failed) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              english ? 'Could not load the pictures.' : 'โหลดรูปไม่สำเร็จ',
              style: textStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.listeningRed,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              english ? 'Try again' : 'ลองอีกครั้ง',
              style: textStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      );
    }
    final progress = total == 0 ? null : loaded / total;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.cardBorder,
            color: AppColors.bananaYellow,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          total == 0
              ? (english ? 'Preparing pictures…' : 'กำลังเตรียมรูป…')
              : (english
                  ? 'Loading pictures $loaded/$total'
                  : 'กำลังโหลดรูป $loaded/$total'),
          style: textStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedGray,
          ),
        ),
      ],
    );
  }
}
