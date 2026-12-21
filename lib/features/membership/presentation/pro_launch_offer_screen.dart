import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/purchase_service.dart';
import '../domain/membership_catalog.dart';
import '../membership_providers.dart';
import 'membership_copy.dart';
import 'membership_purchase_feedback.dart';
import 'purchase_sign_in_page.dart';
import 'membership_theme.dart';
import 'widgets/early_bird_layout.dart';
import 'widgets/membership_yearly_countdown.dart';


/// Screen 08 — Banana Pro Launch Offer paywall.
/// Layout mirrors Early Bird purchase (page 06) with Pro blue styling from the
/// updated `subscription-overview.html` mock.
class ProLaunchOfferScreen extends ConsumerStatefulWidget {
  const ProLaunchOfferScreen({super.key});

  @override
  ConsumerState<ProLaunchOfferScreen> createState() =>
      _ProLaunchOfferScreenState();
}

class _ProLaunchOfferScreenState extends ConsumerState<ProLaunchOfferScreen> {
  static const _benefits = <(String, String)>[
    ('กล้วยวันละ 24 ลูก', 'เติมให้ทุกชั่วโมง · สะสมได้สูงสุด 25 ลูก'),
    ('All Games', 'ปลดล็อกทุกเกมฝึกภาษาอังกฤษ'),
    ('All Lessons', 'ปลดล็อกทุกบทเรียน'),
    ('Video Practice', 'ฝึก Dictation & Shadowing จากคลิป'),
    ('Live Talk', 'ฝึกพูดภาษาอังกฤษกับเพื่อน ๆ'),
    ('Free Talk', 'สนทนากับ AI ได้อย่างอิสระ'),
    ('Banana Original Series', 'สนุกกับซีรีส์ภาษาอังกฤษสุดพิเศษ'),
  ];

  static const _inviteBlue = Color(0xFF9AD9FF);
  static const _productBlue = Color(0xFF8BCFFF);
  static const _priceBlue = Color(0xFF8BCFFF);
  static const _subBlue = Color(0xFFB8C5D9);
  static const _monthBlue = Color(0xFFD4EFFF);
  static const _yearBlue = Color(0xFFDBE6F7);

  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(analyticsServiceProvider).log(
      'membership_paywall_viewed',
      {'screen': 'pro_launch_offer'},
    ));
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _buy(MembershipStoreProduct? product) async {
    if (_busy) return;
    if (product == null) {
      showMembershipStoreUnavailable(context);
      return;
    }
    final proceed = await confirmPurchaseSignIn(context, ref);
    if (!proceed || !mounted) return;
    setState(() => _busy = true);
    try {
      final status = await ref
          .read(membershipActionsProvider)
          .purchase(product, screen: 'pro_launch_offer');
      if (!mounted) return;
      showMembershipPurchaseResult(context, status);
      _close();
    } on PurchaseCancelledException {
      if (mounted) setState(() => _busy = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMembershipPurchaseFailed(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    const palette = MembershipPalette.pro;
    final offer = ref.watch(proLaunchOfferConfigProvider);
    final productId =
        MembershipPlanInfo.pro.productIds[MembershipPeriod.year1]!;
    final product = ref
        .watch(
            membershipStoreProductsProvider(MembershipOfferings.membership))
        .valueOrNull?[productId];
    // The store decides the real price: the launch price only for users who
    // can still get the first-year offer, else the regular yearly price.
    final regularLabel = product != null
        ? _plainThb(product.priceString)
        : formatThb(MembershipPlanInfo.pro.prices[MembershipPeriod.year1]!);
    final launch = product == null || product.hasIntroOffer;
    final priceLabel = launch
        ? (product?.introPriceString != null
            ? _plainThb(product!.introPriceString!)
            : formatThb(offer.priceThb))
        : regularLabel;
    final wasPriceLabel = formatThb(offer.wasPriceThb);
    final monthlyLabel = launch
        ? offer.monthlyText
        : (MembershipPlanInfo.pro.prices[MembershipPeriod.year1]! / 12)
            .toStringAsFixed(2);
    final renewalNote = launch
        ? 'ราคา $priceLabel สำหรับปีแรก จากนั้นต่ออายุอัตโนมัติ $regularLabel/ปี\n'
            'ยกเลิกได้ทุกเมื่อในการตั้งค่าสโตร์'
        : MembershipCopy.earlyBirdRenewalNote;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    const footerHeight = 132.0;

    return Scaffold(
      backgroundColor: MembershipColors.background,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF101C38),
                    Color(0xFF13151E),
                    MembershipColors.background,
                  ],
                  stops: [0, 0.58, 1],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.05),
                  radius: 0.95,
                  colors: [
                    const Color(0xFF46A7FF).withValues(alpha: 0.20),
                    Colors.transparent,
                  ],
                  stops: const [0, 0.42],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                SizedBox(
                  height: 36,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        _CloseButton(onTap: _close),
                        const Spacer(),
                        Text(
                          'Banana Pro',
                          style: membershipText(12,
                              weight: FontWeight.w600,
                              color: const Color(0xFFD7E6FF)),
                        ),
                        const Spacer(),
                        const SizedBox(width: 36),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                        20, 2, 20, footerHeight + bottomInset + 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 210,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF3191FF)
                                      .withValues(alpha: 0.28),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/membership/pro_exclusive_access_card.webp',
                              fit: BoxFit.contain,
                              semanticLabel: 'การ์ด Banana Pro โทนน้ำเงิน',
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          launch
                              ? '✦ BANANA PRO LAUNCH OFFER ✦'
                              : '✦ BANANA PRO ✦',
                          textAlign: TextAlign.center,
                          style: membershipText(10,
                              weight: FontWeight.w700,
                              color: _inviteBlue,
                              letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'ปลดล็อกทุกความสนุก',
                          textAlign: TextAlign.center,
                          style: membershipText(22,
                              weight: FontWeight.w700,
                              color: const Color(0xFFF7F9FF),
                              height: 1.35),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Banana Pro',
                          textAlign: TextAlign.center,
                          style: membershipText(27,
                              weight: FontWeight.w700,
                              color: _productBlue,
                              height: 1.2),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'สิทธิ์ฝึกภาษาอังกฤษครบทุกแบบ ในราคาเปิดตัว',
                          textAlign: TextAlign.center,
                          style: membershipText(12,
                              color: _subBlue, height: 1.5),
                        ),
                        const SizedBox(height: 8),
                        // Mock: `.launch-was-price` — regular price struck through.
                        if (launch)
                        Text.rich(
                          TextSpan(
                            style: membershipText(11,
                                color: const Color(0xFFAAB3C3)),
                            children: [
                              const TextSpan(text: 'ราคาปกติ '),
                              TextSpan(
                                text: '$wasPriceLabel/ปี',
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  decorationThickness: 1.5,
                                  decorationColor: Color(0xFFAAB3C3),
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(
                              text: '$priceLabel ',
                              style: membershipText(50,
                                  weight: FontWeight.w700,
                                  color: _priceBlue,
                                  height: 1.15),
                            ),
                            TextSpan(
                              text: '/ ปี',
                              style: membershipText(15, color: _yearBlue),
                            ),
                          ]),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'เฉลี่ยเพียง ฿$monthlyLabel / เดือน',
                          textAlign: TextAlign.center,
                          style: membershipText(13,
                              weight: FontWeight.w700, color: _monthBlue),
                        ),
                        MembershipYearlyCountdown(
                          palette: palette,
                          endsAt: ref.watch(yearlyOfferEndsAtProvider),
                        ),
                        // Mock: `.launch-feature-heading`
                        const SizedBox(height: 16),
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: Color(0x18FFFFFF)),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Banana Pro ได้อะไรบ้าง',
                                  style: membershipText(15,
                                      weight: FontWeight.w700,
                                      color: const Color(0xFFF7F9FF),
                                      height: 1.35),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                        for (var i = 0; i < _benefits.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _BenefitRow(
                            title: _benefits[i].$1,
                            subtitle: _benefits[i].$2,
                          ),
                        ],
                        const SizedBox(height: 8),
                        MembershipRestoreLink(busy: _busy),
                        const MembershipLegalLinks(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xEE171923),
                    Color(0xFF17181C),
                  ],
                ),
                border: Border(
                  top: BorderSide(color: Color(0x13FFFFFF)),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + bottomInset),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MembershipPrimaryButton(
                      label: 'เริ่มใช้ Banana Pro · $priceLabel/ปี',
                      palette: palette,
                      loading: _busy,
                      onPressed: () => _buy(product),
                    ),
                    MembershipFine(
                      'ตรวจสอบรายละเอียดและเงื่อนไขก่อนยืนยันการซื้อ\n'
                      '$renewalNote',
                      top: 8,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "฿360.00" → "฿360" (store strings carry satang).
String _plainThb(String storePrice) =>
    storePrice.replaceFirst(RegExp(r'[.,]00(?=\D*$)'), '');

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'ปิด',
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Center(
            child: Text('×',
                style: membershipText(23, color: const Color(0xFFD7E6FF))),
          ),
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 19,
          height: 19,
          margin: const EdgeInsets.only(top: 1),
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFF18395B),
            shape: BoxShape.circle,
          ),
          child: Text(
            '✓',
            style: membershipText(11,
                weight: FontWeight.w700, color: const Color(0xFF8CD4FF)),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: membershipText(12,
                    weight: FontWeight.w700,
                    color: const Color(0xFFE8EEF9),
                    height: 1.4),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: membershipText(10.5,
                    color: const Color(0xFFB8C5D9), height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
