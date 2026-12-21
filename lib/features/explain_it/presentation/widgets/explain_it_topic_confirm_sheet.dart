import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/user_error_feedback.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../data/explain_it_providers.dart';
import '../../domain/explain_it_pools.dart';
import '../../domain/explain_it_progress.dart';
import '../../domain/explain_it_topics.dart';
import '../../../home/presentation/widgets/rewarded_banana_card.dart';
import '../../../referral/presentation/invite_friends_card.dart';
import '../../../subscription/subscription_access.dart';

Future<void> showExplainItTopicConfirmSheet(
  BuildContext context,
  WidgetRef ref, {
  required ExplainItTopic topic,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => ExplainItTopicConfirmSheet(topic: topic),
  );
}

class ExplainItTopicConfirmSheet extends ConsumerStatefulWidget {
  const ExplainItTopicConfirmSheet({super.key, required this.topic});

  final ExplainItTopic topic;

  @override
  ConsumerState<ExplainItTopicConfirmSheet> createState() =>
      _ExplainItTopicConfirmSheetState();
}

class _ExplainItTopicConfirmSheetState
    extends ConsumerState<ExplainItTopicConfirmSheet> {
  bool _starting = false;

  int get _cost => ExplainItTopics.bananaCost;

  Future<void> _play() async {
    if (_starting) return;

    final locale = ref.read(contentLocaleProvider);
    final profile = ref.read(homeProfileProvider);
    final cost = _cost;

    if (!canAffordBananas(ref, profile.bananaBalance, cost)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.notEnoughBananasLabel(cost, locale),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _starting = true);
    try {
      await ref.read(explainItRepositoryProvider).startTopic(widget.topic.id);
      final refreshed = await ref.refresh(userProfileProvider.future);
      await hydrateLocalProfileFromServer(
        ref.read(sharedPreferencesProvider),
        refreshed,
      );
      await ref.read(explainItPlayedProvider.notifier).markPlayed(
            topicId: widget.topic.id,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      context.push('/games/explain-it/${widget.topic.id}');
    } on DioException catch (e) {
      if (!mounted) return;
      final isInsufficient = e.response?.statusCode == 400;
      final message = isInsufficient
          ? ContentLocaleResolver.notEnoughBananasLabel(
              ExplainItTopics.bananaCost,
              locale,
            )
          : ContentLocaleResolver.isEnglish(locale)
              ? 'Could not start — try again'
              : 'เริ่มไม่ได้ — ลองอีกครั้ง';
      if (isInsufficient) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
      } else {
        showUserErrorSnackBar(
          context,
          source: 'explain_it_start',
          message: message,
        );
      }
    } catch (error) {
      if (!mounted) return;
      final apiMessage = error is ApiException ? error.message : null;
      showUserErrorSnackBar(
        context,
        source: 'explain_it_start',
        message: apiMessage ??
            (ContentLocaleResolver.isEnglish(locale)
                ? 'Could not start — try again'
                : 'เริ่มไม่ได้ — ลองอีกครั้ง'),
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final profile = ref.watch(homeProfileProvider);
    final cost = _cost;
    final canPlay =
        watchCanAffordBananas(ref, profile.bananaBalance, cost) && !_starting;
    final insufficient =
        !watchCanAffordBananas(ref, profile.bananaBalance, cost) && !_starting;
    final topic = widget.topic;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          const SizedBox(height: AppSpacing.lg),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(topic.emoji, style: AppTheme.emoji(28)),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      topic.titleFor(english: en),
                      style: textStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                ContentLocaleResolver.sayItQuestionsCount(
                  locale,
                  ExplainItPools.dealCount,
                ),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (insufficient) ...[
            const RewardedBananaCard(),
            const InviteFriendsCard(),
            const SizedBox(height: AppSpacing.sm),
          ],
          PrimaryButton(
            label: insufficient
                ? ContentLocaleResolver.notEnoughBananasShortLabel(locale)
                : ContentLocaleResolver.sayItPlayCta(locale),
            enabled: canPlay,
            onPressed: canPlay ? _play : null,
            leading: cost > 0
                ? _BananaCostLeading(enabled: canPlay, cost: cost)
                : null,
          ),
        ],
      ),
    );
  }
}

class _BananaCostLeading extends StatelessWidget {
  const _BananaCostLeading({required this.enabled, required this.cost});

  final bool enabled;
  final int cost;

  @override
  Widget build(BuildContext context) {
    final costColor = enabled ? AppColors.charcoal : AppColors.mutedGray;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.levelCardYellow
                : AppColors.levelCardYellow.withValues(alpha: 0.6),
            shape: BoxShape.circle,
          ),
          child: Image.asset(
            'assets/images/home/banana_icon.webp',
            width: 20,
            height: 20,
            errorBuilder: (_, __, ___) => Text('🍌', style: AppTheme.emoji(16)),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$cost',
          style: AppTheme.latin(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: costColor,
          ),
        ),
      ],
    );
  }
}
