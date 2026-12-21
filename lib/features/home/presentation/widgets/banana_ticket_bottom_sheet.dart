import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/entities/entities.dart';
import '../../../membership/domain/presale_config.dart';
import '../../../membership/membership_providers.dart';
import '../../../membership/presentation/membership_routes.dart';
import '../../../membership/presentation/widgets/settings_membership_entry.dart';
import '../../../referral/presentation/invite_friends_card.dart';
import 'rewarded_banana_card.dart';
import '../../../shop/presentation/banana_shop_sheet.dart';

Future<void> showBananaTicketBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => const BananaTicketBottomSheet(),
  );
}

class BananaTicketBottomSheet extends ConsumerWidget {
  const BananaTicketBottomSheet({super.key});

  Future<void> _onBuyTap(BuildContext context, WidgetRef ref) async {
    if (!context.mounted) return;
    Navigator.of(context).pop();
    if (context.mounted) {
      unawaited(showBananaShopSheet(context));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final rules = profile?.bananaTicket ?? BananaTicketRules.defaults;
    final balance = profile?.bananaBalance ?? 0;
    final free = profile?.freeBananas ??
        UserProfile.resolveFreeBananaBalance(bananaBalance: balance);
    final saved = profile?.accumulatedBananas ??
        (balance - free < 0 ? 0 : balance - free);
    final maxFree = rules.maxBalance;
    final nextAt = profile?.nextBananaRefillAt;
    final nextRefillIn = nextAt == null
        ? null
        : (() {
            final left = nextAt.difference(DateTime.now());
            return left.isNegative ? Duration.zero : left;
          })();
    // Normal sale replaces the coffee tip jar with the Pro Max upgrade.
    final showUpgrade = ref.watch(presalePhaseProvider) == PresalePhase.normal;
    final showShop = !showUpgrade &&
        (ref.watch(featureFlagsProvider).valueOrNull?.iapEnabled ?? true);

    const card = Color(0xFFFFF7E8);
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.bananaWalletTitle(locale),
                  style: textStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              Material(
                color: card,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.close_rounded,
                      size: 22,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Hero: total balance.
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/home/banana_icon.webp',
                  width: 44,
                  height: 44,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) =>
                      Text('🍌', style: AppTheme.emoji(36)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _comma(balance),
                          style: AppTheme.latin(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            color: AppColors.charcoal,
                            height: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ContentLocaleResolver.bananaWalletTotalLabel(locale),
                        style: textStyle(
                          fontSize: 13,
                          color: AppColors.mutedGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          // Free bananas.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.bananaWalletFreeTitle(locale),
                  style: textStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              Text(
                '$free',
                style: AppTheme.latin(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
              Text(
                ' / $maxFree',
                style: AppTheme.latin(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _FreePips(filled: free, max: maxFree),
          const SizedBox(height: 12),
          Text(
            '${ContentLocaleResolver.bananaWalletFreeRefill(maxFree, rules.refillHours, locale)}'
            ' · ${ContentLocaleResolver.bananaWalletUseFirst(locale)}',
            style: textStyle(
              fontSize: 13,
              color: AppColors.mutedGray,
              height: 1.4,
            ),
          ),
          if (free < maxFree && nextRefillIn != null) ...[
            const SizedBox(height: 4),
            Text(
              ContentLocaleResolver.bananaWalletNextRefill(
                nextRefillIn,
                locale,
              ),
              style: textStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ),
            ),
          ],
          const SizedBox(height: 24),
          // Saved bananas.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    ContentLocaleResolver.bananaWalletSavedTitle(locale),
                    style: textStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
                Text(
                  _comma(saved),
                  style: AppTheme.latin(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isEn ? 'Get more bananas' : 'รับกล้วยเพิ่ม',
            style: textStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF8A7A6E),
            ),
          ),
          const SizedBox(height: 8),
          const RewardedBananaCard(soft: true),
          const InviteFriendsCard(soft: true),
          if (showUpgrade) ...[
            const SizedBox(height: 12),
            MembershipUpgradeMenuButton(
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                unawaited(router.push(MembershipRoutes.plansFor()));
              },
            ),
          ],
          if (showShop) ...[
            const SizedBox(height: 12),
            PrimaryButton(
              label: ContentLocaleResolver.bananaShopBuyMore(locale),
              onPressed: () => _onBuyTap(context, ref),
              leading: Text('☕', style: AppTheme.emoji(20)),
            ),
          ],
        ],
      ),
    );
  }
}

String _comma(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

class _FreePips extends StatelessWidget {
  const _FreePips({required this.filled, required this.max});

  final int filled;
  final int max;

  @override
  Widget build(BuildContext context) {
    final count = max <= 0 ? 1 : max;
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: Container(
              height: 10,
              margin: EdgeInsets.only(right: i == count - 1 ? 0 : 8),
              decoration: BoxDecoration(
                color: i < filled
                    ? AppColors.journeyProgress
                    : AppColors.cardBorder,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
      ],
    );
  }
}
