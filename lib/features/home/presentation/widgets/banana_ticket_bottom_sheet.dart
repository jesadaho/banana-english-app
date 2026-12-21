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

    final empty = balance <= 0;
    final full = free >= maxFree;
    // How far the next free banana has filled, for the partly-filled pip.
    final refillTotal = Duration(hours: rules.refillHours);
    final nextFill = full || nextRefillIn == null || refillTotal.inSeconds <= 0
        ? 0.0
        : (1 - nextRefillIn.inSeconds / refillTotal.inSeconds).clamp(0.0, 1.0);
    final inviteOn =
        ref.watch(featureFlagsProvider).valueOrNull?.referralEnabled ?? true;

    void openPlans() {
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      unawaited(router.push(MembershipRoutes.plansFor()));
    }

    void openInvite() {
      final router = GoRouter.of(context);
      Navigator.of(context).maybePop();
      unawaited(router.push('/invite'));
    }

    const muted = Color(0xFF8A7D70);
    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        10,
        24,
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
                color: const Color(0xFFE5DED4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.bananaWalletTitle(locale),
                  style: textStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
              ),
              Material(
                color: const Color(0xFFF5F1EA),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Color(0xFF6D6258),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Hero: one total, split into free + saved right under it.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Opacity(
                opacity: empty ? 0.45 : 1,
                child: ColorFiltered(
                  colorFilter: empty
                      ? const ColorFilter.matrix(_grey)
                      : const ColorFilter.mode(
                          Colors.transparent,
                          BlendMode.dst,
                        ),
                  child: Image.asset(
                    'assets/images/home/banana_icon.webp',
                    width: 52,
                    height: 52,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) =>
                        Text('🍌', style: AppTheme.emoji(40)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _comma(balance),
                    key: const ValueKey('banana_wallet_total'),
                    style: AppTheme.latin(
                      fontSize: 60,
                      fontWeight: FontWeight.w800,
                      color:
                          empty ? const Color(0xFFC9BFB3) : AppColors.charcoal,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: isEn ? 'Free ' : 'ฟรี '),
                TextSpan(
                  text: '$free',
                  style: const TextStyle(color: AppColors.charcoal),
                ),
                TextSpan(text: isEn ? '  ·  Saved ' : '  ·  สะสม '),
                TextSpan(
                  text: _comma(saved),
                  style: const TextStyle(color: AppColors.charcoal),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            style: textStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: muted,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6EF),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                isEn
                    ? '1 banana = 1 lesson or 5 min Free Talk · free ones go first'
                    : '1 กล้วย = 1 บทเรียน หรือคุยกับครู 5 นาที · ใช้กล้วยฟรีก่อน',
                textAlign: TextAlign.center,
                style: textStyle(fontSize: 12, color: const Color(0xFF9A8C7E)),
              ),
            ),
          ),
          const SizedBox(height: 22),
          _FreePips(filled: free, max: maxFree, nextFill: nextFill),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                full
                    ? (isEn ? 'Full' : 'เต็มแล้ว')
                    : (isEn ? 'Free $free/$maxFree' : 'ฟรี $free/$maxFree'),
                style: textStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  full
                      ? (isEn
                          ? 'Refills after you use one'
                          : 'ใช้แล้วจะเริ่มเติมให้')
                      : nextRefillIn != null
                          ? ContentLocaleResolver.bananaWalletNextRefill(
                              nextRefillIn,
                              locale,
                            )
                          : ContentLocaleResolver.bananaWalletFreeRefill(
                              maxFree,
                              rules.refillHours,
                              locale,
                            ),
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle(
                    fontSize: 13,
                    fontWeight: full ? FontWeight.w500 : FontWeight.w700,
                    color: full ? muted : const Color(0xFFC98A00),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (empty && showUpgrade) ...[
            // Out of bananas: the paid way on is the first thing you see.
            _ProCard(isEn: isEn, textStyle: textStyle, onTap: openPlans),
            const SizedBox(height: 12),
            const RewardedBananaCard(look: RewardedBananaLook.walletSecondary),
            if (inviteOn)
              _InviteLink(isEn: isEn, textStyle: textStyle, onTap: openInvite),
          ] else ...[
            const RewardedBananaCard(look: RewardedBananaLook.walletPrimary),
            if (showUpgrade) ...[
              const SizedBox(height: 12),
              _ProRow(isEn: isEn, textStyle: textStyle, onTap: openPlans),
            ],
            if (inviteOn) ...[
              const SizedBox(height: 4),
              _InviteRow(isEn: isEn, textStyle: textStyle, onTap: openInvite),
            ],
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

typedef _TextStyleFn = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

const _grey = <double>[
  0.33, 0.33, 0.33, 0, 0, //
  0.33, 0.33, 0.33, 0, 0, //
  0.33, 0.33, 0.33, 0, 0, //
  0, 0, 0, 1, 0,
];

const _gold = LinearGradient(
  colors: [Color(0xFFFFE29A), Color(0xFFF6C945), Color(0xFFE9A92B)],
);

/// Dark espresso Pro row with gold type, a crown and a slow light sweep.
class _ProRow extends StatefulWidget {
  const _ProRow({
    required this.isEn,
    required this.textStyle,
    required this.onTap,
  });

  final bool isEn;
  final _TextStyleFn textStyle;
  final VoidCallback onTap;

  @override
  State<_ProRow> createState() => _ProRowState();
}

class _ProRowState extends State<_ProRow> with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
      _sweep.repeat();
    });
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Container(
      key: const ValueKey('banana_wallet_pro'),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(color: Color(0xFF1A130E), offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: const Color(0xFF6B5131)),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF2E2219), Color(0xFF3D2C1E), Color(0xFF2A1F17)],
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onTap,
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _sweep,
                      builder: (context, _) {
                        // Rest for the first half, then glide across.
                        final t = ((_sweep.value - .55) / .45).clamp(0.0, 1.0);
                        return FractionalTranslation(
                          translation: Offset(-0.3 + 1.6 * t, 0),
                          child: const FractionallySizedBox(
                            widthFactor: 0.2,
                            alignment: Alignment.centerLeft,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0x00FFE7A0),
                                    Color(0x33FFE7A0),
                                    Color(0x00FFE7A0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/membership/crown_pro.webp',
                          width: 52,
                          height: 52,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, __, ___) => SizedBox(
                            width: 52,
                            child: Center(
                              child: Text('👑', style: AppTheme.emoji(26)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: widget.isEn
                                          ? 'Upgrade to '
                                          : 'อัปเกรดเป็น ',
                                    ),
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.baseline,
                                      baseline: TextBaseline.alphabetic,
                                      child: ShaderMask(
                                        blendMode: BlendMode.srcIn,
                                        shaderCallback: _gold.createShader,
                                        child: Text(
                                          'Pro',
                                          style: AppTheme.latin(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                style: widget.textStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                widget.isEn
                                    ? 'No ads · unlimited bananas on Pro Max'
                                    : 'ไม่มีโฆษณา · Pro Max กล้วยไม่จำกัด',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: widget.textStyle(
                                  fontSize: 12,
                                  color: const Color(0xFFCDB894),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFFFE29A), Color(0xFFE9A92B)],
                            ),
                          ),
                          child: const Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                            color: Color(0xFF2B211B),
                          ),
                        ),
                      ],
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

/// Out of bananas: big gold card that leads with "keep learning now".
class _ProCard extends StatelessWidget {
  const _ProCard({
    required this.isEn,
    required this.textStyle,
    required this.onTap,
  });

  final bool isEn;
  final _TextStyleFn textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('banana_wallet_pro_card'),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE7A0), Color(0xFFF6C945), Color(0xFFEDB232)],
          stops: [0, .55, 1],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44E9A92B),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -10,
            top: -12,
            child: Image.asset(
              'assets/images/membership/crown_pro.webp',
              width: 76,
              height: 76,
              errorBuilder: (_, __, ___) =>
                  Text('👑', style: AppTheme.emoji(40)),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 70),
                child: Text(
                  isEn
                      ? 'Keep learning now, no waiting'
                      : 'เรียนต่อได้เลย ไม่ต้องรอ',
                  style: textStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(right: 70),
                child: Text(
                  isEn
                      ? 'Pro: 24 bananas a day · Pro Max: unlimited'
                      : 'Pro กล้วย 24 ลูก/วัน · Pro Max ไม่จำกัด',
                  style: textStyle(
                    fontSize: 13,
                    color: const Color(0xFF6B4D12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(color: Colors.black, offset: Offset(0, 4)),
                  ],
                ),
                child: Material(
                  color: const Color(0xFF2B211B),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onTap,
                    child: SizedBox(
                      height: 50,
                      child: Center(
                        child: Text(
                          isEn ? 'Upgrade to Pro' : 'อัปเกรดเป็น Pro',
                          style: textStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InviteRow extends StatelessWidget {
  const _InviteRow({
    required this.isEn,
    required this.textStyle,
    required this.onTap,
  });

  final bool isEn;
  final _TextStyleFn textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const ValueKey('banana_wallet_invite'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEn ? 'Invite friends' : 'ชวนเพื่อน',
                    style: textStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                  Text(
                    isEn
                        ? 'A friend buys Pro, you get 30 days of Pro'
                        : 'เพื่อนสมัคร Pro คุณได้ Pro 30 วัน',
                    style: textStyle(
                      fontSize: 12,
                      color: const Color(0xFF9A8C7E),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFC4B8AA),
            ),
          ],
        ),
      ),
    );
  }
}

class _InviteLink extends StatelessWidget {
  const _InviteLink({
    required this.isEn,
    required this.textStyle,
    required this.onTap,
  });

  final bool isEn;
  final _TextStyleFn textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        key: const ValueKey('banana_wallet_invite'),
        onPressed: onTap,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: isEn ? 'Invite friends, get ' : 'ชวนเพื่อน รับ '),
              TextSpan(
                text: isEn ? '30 days of Pro ›' : 'Pro 30 วัน ›',
                style: const TextStyle(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          style: textStyle(fontSize: 13, color: const Color(0xFF8A7D70)),
        ),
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
  const _FreePips({required this.filled, required this.max, this.nextFill = 0});

  final int filled;
  final int max;

  /// 0..1 progress of the next free banana, drawn on the first empty pip.
  final double nextFill;

  @override
  Widget build(BuildContext context) {
    final count = max <= 0 ? 1 : max;
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: Container(
              height: 8,
              margin: EdgeInsets.only(right: i == count - 1 ? 0 : 6),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: i < filled
                    ? const Color(0xFFF6C945)
                    : const Color(0xFFEFE9DF),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.centerLeft,
              child: i == filled && nextFill > 0
                  ? FractionallySizedBox(
                      widthFactor: nextFill,
                      heightFactor: 1,
                      child: const ColoredBox(color: Color(0x66F6C945)),
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
