import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/purchase_service.dart';
import '../../referral/data/referral_repository.dart';
import '../domain/membership_catalog.dart';
import '../membership_providers.dart';
import 'membership_copy.dart';
import 'membership_purchase_feedback.dart';
import 'purchase_sign_in_page.dart';
import 'membership_theme.dart';
import 'widgets/membership_comparison_table.dart';
import 'widgets/membership_sales_hero.dart';
import 'widgets/membership_yearly_countdown.dart';

/// Screens 03A / 03B — Pro and Pro Max as two tabs on one sales page.
class MembershipSalesScreen extends ConsumerStatefulWidget {
  const MembershipSalesScreen({
    super.key,
    this.initialPlan = MembershipPlan.pro,
    this.initialPeriod = MembershipPeriod.year1,
    this.serverDefault = false,
    this.source,
  });

  /// Where the paywall was opened from (e.g. `after_3_sessions`), for analytics.
  final String? source;

  final MembershipPlan initialPlan;

  /// Starting billing period (overridden by the API when [serverDefault] is on).
  final MembershipPeriod initialPeriod;

  /// Preselect the plan the API picks (`GET /membership/paywall`, A/B test).
  final bool serverDefault;

  @override
  ConsumerState<MembershipSalesScreen> createState() =>
      _MembershipSalesScreenState();
}

class _MembershipSalesScreenState extends ConsumerState<MembershipSalesScreen> {
  final _scroll = ScrollController();
  late MembershipPlan _plan = widget.initialPlan;

  /// Plan shown in the hero; lags [_plan] by the fade-out so the swap is hidden.
  late MembershipPlan _heroPlan = widget.initialPlan;
  bool _switching = false;
  late MembershipPeriod _period = widget.initialPeriod;
  bool _scrolled = false;
  bool _busy = false;

  /// Paywall A/B arm from the API (null = not in the test).
  String? _arm;

  /// The learner changed plan or period — a late API answer must not undo it.
  bool _userPicked = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final next = _scroll.offset > 16;
      if (next != _scrolled) setState(() => _scrolled = next);
    });
    if (widget.serverDefault) {
      unawaited(_loadServerDefault());
    } else {
      _logViewed();
    }
  }

  void _logViewed() {
    unawaited(ref.read(analyticsServiceProvider).log(
      'membership_paywall_viewed',
      {
        'screen': 'membership_plans',
        if (widget.source != null) 'source': widget.source!,
        if (_arm != null) 'paywall_arm': _arm!,
        'plan': _plan.name,
        'period': _period.name,
      },
    ));
  }

  Future<void> _loadServerDefault() async {
    try {
      final res = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/membership/paywall')
          .timeout(const Duration(seconds: 3));
      final data = res.data ?? const {};
      final arm = data['arm'];
      final plan = data['plan'] == 'promax'
          ? MembershipPlan.proMax
          : data['plan'] == 'pro'
              ? MembershipPlan.pro
              : null;
      final period = switch (data['period']) {
        'year1' => MembershipPeriod.year1,
        'month3' => MembershipPeriod.month3,
        'month1' => MembershipPeriod.month1,
        _ => null,
      };
      if (mounted && !_userPicked) {
        setState(() {
          _arm = arm is String ? arm : null;
          if (plan != null) {
            _plan = plan;
            _heroPlan = plan;
          }
          if (period != null) _period = period;
        });
      }
    } on DioException catch (_) {
      // Keep the app default (Pro yearly).
    } on TimeoutException catch (_) {
      // Keep the app default (Pro yearly).
    } catch (_) {}
    if (mounted) _logViewed();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Tabs, prices and table switch right away; the Teacher B hero fades
  /// out, swaps, then fades back in.
  Future<void> _switchPlan(MembershipPlan plan) async {
    if (plan == _plan) return;
    _userPicked = true;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      setState(() {
        _plan = plan;
        _heroPlan = plan;
      });
      return;
    }
    setState(() {
      _plan = plan;
      _switching = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 170));
    if (!mounted || _plan != plan) return;
    setState(() {
      _heroPlan = plan;
      _switching = false;
    });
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
          .purchase(
            product,
            screen: widget.source == null
                ? 'membership_plans'
                : 'membership_plans_${widget.source}',
            paywallArm: _arm,
          );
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
    final palette = MembershipPalette.of(_plan);
    final info = MembershipPlanInfo.of(_plan);
    final coupon = ref.watch(inviteCouponProvider);
    final offeringId = coupon.active
        ? (coupon.offeringId.isNotEmpty
            ? coupon.offeringId
            : MembershipOfferings.invite10)
        : MembershipOfferings.membership;
    final store =
        ref.watch(membershipStoreProductsProvider(offeringId)).valueOrNull ??
            const {};
    // A coupon holder must never be sent to a full-price store product.
    final selectedProduct = store[info.productIds[_period]];
    final listPrice = info.prices[_period]!;
    // First-year offer (e.g. Play `pro-launch-299`) when this user can get it.
    final selectedPrice = selectedProduct?.introPriceString ??
        selectedProduct?.priceString ??
        (coupon.active ? 'รอราคาส่วนลด' : formatThb(listPrice));
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final locale = ref.watch(contentLocaleProvider);
    final heroVariant =
        ref.watch(featureFlagsProvider).valueOrNull?.membershipSalesHero;
    final yearlyEndsAt = ref.watch(yearlyOfferEndsAtProvider);

    return Scaffold(
      backgroundColor: MembershipColors.background,
      body: DecoratedBox(
        decoration: membershipBackground(palette),
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(0, topInset, 0, 105 + bottomInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedSlide(
                      duration: const Duration(milliseconds: 220),
                      offset: Offset(0, _switching ? 0.02 : 0),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: _switching ? 0 : 1,
                        child: MembershipSalesHero(
                          key: ValueKey('$_heroPlan-$heroVariant'),
                          plan: _heroPlan,
                          variant: heroVariant,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 6, 0, 4),
                            child: Text('เลือกแพ็กเกจที่ใช่\nแล้วไปฝึกพูดกัน',
                                textAlign: TextAlign.center,
                                style: membershipText(16,
                                    weight: FontWeight.w700, height: 1.45)),
                          ),
                          if (coupon.active) ...[
                            const SizedBox(height: 8),
                            Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1AD),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: const Color(0xFFE2BD43)),
                                ),
                                child: Text(
                                  ContentLocaleResolver.referralCouponBadge(
                                      locale),
                                  style: membershipText(13,
                                      weight: FontWeight.w700,
                                      color: const Color(0xFF503A26)),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          _PlanTabs(
                            plan: _plan,
                            palette: palette,
                            onChanged: _switchPlan,
                          ),
                          const SizedBox(height: 15),
                          // Price cards slide as one block in lockstep with
                          // the tabs: Pro Max in from the right, Pro from the left.
                          _SlidingPlanBlock(
                            plan: _plan,
                            builder: (p) {
                              final pInfo = MembershipPlanInfo.of(p);
                              final pPalette = MembershipPalette.of(p);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final period in const [
                                    MembershipPeriod.year1,
                                    MembershipPeriod.month3,
                                    MembershipPeriod.month1,
                                  ]) ...[
                                    _PeriodOption(
                                      info: pInfo,
                                      palette: pPalette,
                                      period: period,
                                      selected: period == _period,
                                      storePrice:
                                          store[pInfo.productIds[period]]
                                              ?.priceString,
                                      introPrice:
                                          store[pInfo.productIds[period]]
                                              ?.introPriceString,
                                      couponActive: coupon.active,
                                      yearlyEndsAt: yearlyEndsAt,
                                      onTap: () => setState(() {
                                        _userPicked = true;
                                        _period = period;
                                      }),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                ],
                              );
                            },
                          ),
                          MembershipComparisonTable(plan: _plan),
                          const SizedBox(height: 20),
                          Text(
                            '${info.name} · ${_period.label} — ชำระ $selectedPrice',
                            textAlign: TextAlign.center,
                            style: membershipText(11),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _plan == MembershipPlan.proMax
                                ? '${MembershipCopy.unlimitedBananaNote}\n${MembershipCopy.renewalNote}'
                                : MembershipCopy.renewalNote,
                            textAlign: TextAlign.center,
                            style: membershipText(9,
                                color: const Color(0xFFA0A1AB), height: 1.5),
                          ),
                          MembershipRestoreLink(busy: _busy),
                          const MembershipLegalLinks(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Sticky close bar that frosts once the page scrolls.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRect(
                child: BackdropFilter(
                  filter: _scrolled
                      ? ImageFilter.blur(sigmaX: 12, sigmaY: 12)
                      : ImageFilter.blur(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: EdgeInsets.only(top: topInset),
                    height: topInset + 48,
                    decoration: BoxDecoration(
                      color: _scrolled
                          ? const Color(0xF017181C)
                          : const Color(0x0017181C),
                      border: Border(
                        bottom: BorderSide(
                          color: _scrolled
                              ? const Color(0x1CFFFFFF)
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 14),
                      child: Semantics(
                        button: true,
                        label: 'ปิด',
                        child: InkResponse(
                          onTap: _close,
                          radius: 22,
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Center(
                              child: Text('×',
                                  style: membershipText(26,
                                      color: Colors.white, height: 1)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 24 + bottomInset),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      MembershipColors.background.withValues(alpha: 0),
                      MembershipColors.background,
                    ],
                    stops: const [0, 0.18],
                  ),
                ),
                child: MembershipPrimaryButton(
                  palette: palette,
                  label: 'เลือก ${info.name}',
                  priceTag: selectedPrice,
                  sparkle: _plan == MembershipPlan.proMax,
                  loading: _busy,
                  onPressed: selectedProduct == null
                      ? null
                      : () => _buy(selectedProduct),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanTabs extends StatelessWidget {
  const _PlanTabs({
    required this.plan,
    required this.palette,
    required this.onChanged,
  });

  final MembershipPlan plan;
  final MembershipPalette palette;
  final ValueChanged<MembershipPlan> onChanged;

  static const _slide = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion ? Duration.zero : _slide;
    final isPro = plan == MembershipPlan.pro;

    Widget tab(MembershipPlan value, String label) {
      final selected = value == plan;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: GestureDetector(
            onTap: () => onChanged(value),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  style: membershipText(13,
                      weight: FontWeight.w700,
                      color: selected
                          ? MembershipColors.onAccent
                          : const Color(0xFFA5A6AD)),
                  child: Text(label),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Gradient border: outer gradient box with a 1 px inset dark fill.
    return Container(
      decoration: BoxDecoration(
        gradient: palette.gradient,
        borderRadius: BorderRadius.circular(30),
      ),
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF222329),
          borderRadius: BorderRadius.circular(29),
        ),
        padding: const EdgeInsets.all(4),
        child: Stack(
          children: [
            // Selected pill slides left / right under the labels.
            Positioned.fill(
              child: AnimatedAlign(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: isPro ? Alignment.centerLeft : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: isPro ? 0 : 1.5,
                      right: isPro ? 1.5 : 0,
                    ),
                    child: AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        gradient: palette.gradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: palette.glow.withValues(alpha: 0.16),
                            blurRadius: 12,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(children: [
              tab(MembershipPlan.pro, 'Pro'),
              const SizedBox(width: 3),
              tab(MembershipPlan.proMax, 'Pro Max'),
            ]),
          ],
        ),
      ),
    );
  }
}

/// Slides the old and new plan blocks together with one controller, so the
/// outgoing block's trailing edge always touches the incoming block (no
/// overlap, no gap).
class _SlidingPlanBlock extends StatefulWidget {
  const _SlidingPlanBlock({required this.plan, required this.builder});

  final MembershipPlan plan;
  final Widget Function(MembershipPlan plan) builder;

  @override
  State<_SlidingPlanBlock> createState() => _SlidingPlanBlockState();
}

class _SlidingPlanBlockState extends State<_SlidingPlanBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _PlanTabs._slide,
    value: 1,
  );
  MembershipPlan? _from;

  @override
  void didUpdateWidget(covariant _SlidingPlanBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan == widget.plan) return;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _from = null;
      _controller.value = 1;
      return;
    }
    _from = oldWidget.plan;
    _controller.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _from = null);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.builder(widget.plan);
    final from = _from;
    if (from == null) return current;
    // Same direction as the tab pill.
    final dir = widget.plan == MembershipPlan.proMax ? 1.0 : -1.0;
    // Travel a full screen width (+ glow) so the outgoing block fully
    // leaves the screen instead of stopping inside the side padding.
    final travel = MediaQuery.sizeOf(context).width + 24;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        return Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: Offset(-dir * t * travel, 0),
              child: widget.builder(from),
            ),
            Transform.translate(
              offset: Offset(dir * (1 - t) * travel, 0),
              child: current,
            ),
          ],
        );
      },
    );
  }
}

class _PeriodOption extends StatelessWidget {
  const _PeriodOption({
    required this.info,
    required this.palette,
    required this.period,
    required this.selected,
    required this.onTap,
    this.storePrice,
    this.introPrice,
    this.couponActive = false,
    required this.yearlyEndsAt,
  });

  /// First-period offer price this user will pay (store-checked), if any.
  final String? introPrice;
  final DateTime? yearlyEndsAt;

  final MembershipPlanInfo info;
  final MembershipPalette palette;
  final MembershipPeriod period;
  final bool selected;
  final VoidCallback onTap;
  final String? storePrice;
  final bool couponActive;

  @override
  Widget build(BuildContext context) {
    final yearly = period == MembershipPeriod.year1;
    final regular = storePrice ??
        (couponActive ? 'รอราคาส่วนลด' : formatThb(info.prices[period]!));
    final price = introPrice ?? regular;
    final inner = Container(
      constraints: BoxConstraints(minHeight: yearly ? 76 : 66),
      padding: EdgeInsets.symmetric(
          horizontal: selected ? 11 : 12, vertical: selected ? 8 : 9),
      decoration: BoxDecoration(
        color: selected ? palette.tint : MembershipColors.surface,
        borderRadius: BorderRadius.circular(selected ? 14 : 16),
        border: selected ? null : Border.all(color: const Color(0xFF383940)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: selected ? palette.gradient : null,
                  border:
                      selected ? null : Border.all(color: const Color(0xFF73747C)),
                ),
                alignment: Alignment.center,
                child: selected
                    ? Text('✓',
                        style: membershipText(10,
                            weight: FontWeight.w700,
                            color: const Color(0xFF15171B)))
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      Text(period.label,
                          style: membershipText(13, weight: FontWeight.w700)),
                      if (yearly) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 3),
                          decoration: BoxDecoration(
                            gradient: palette.gradient,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('คุ้มที่สุด',
                              style: membershipText(8,
                                  weight: FontWeight.w700,
                                  color: const Color(0xFF15171B))),
                        ),
                      ],
                    ]),
                    const SizedBox(height: 2),
                    Text(info.perPeriodNote(period),
                        style: membershipText(10, color: const Color(0xFFB1B2BA))),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (yearly)
                    Text(
                      formatThb(info.prices[MembershipPeriod.month1]! * 12),
                      semanticsLabel:
                          'ราคาเปรียบเทียบเมื่อจ่ายรายเดือนครบ 12 เดือน',
                      style: membershipText(12,
                              color: const Color(0xFFB1B2BA), height: 1.4)
                          .copyWith(
                        decoration: TextDecoration.lineThrough,
                        decorationColor: const Color(0xFFB1B2BA),
                      ),
                    ),
                  Text(price, style: membershipText(20, weight: FontWeight.w700)),
                  // Store rule: say what it renews at after the offer.
                  if (introPrice != null)
                    Text(
                      '${yearly ? 'ปีแรก' : 'งวดแรก'} · ต่ออายุ $regular',
                      style: membershipText(10, color: const Color(0xFFB1B2BA)),
                    ),
                ],
              ),
            ],
          ),
          if (yearly && !couponActive)
            MembershipYearlyCountdown(
              palette: palette,
              compact: true,
              endsAt: yearlyEndsAt,
            ),
        ],
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: selected
            ? Container(
                decoration: BoxDecoration(
                  gradient: palette.gradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: palette.glow.withValues(alpha: 0.09),
                      blurRadius: 17,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(2),
                child: inner,
              )
            : inner,
      ),
    );
  }
}
