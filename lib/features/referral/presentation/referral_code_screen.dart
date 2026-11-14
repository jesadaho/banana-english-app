import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../membership/presentation/membership_routes.dart';
import '../data/referral_repository.dart';
import '../domain/referral_attribution.dart';

/// "เพื่อนชวนคุณมาใช่ไหม?" — onboarding step after the acquisition survey,
/// and the profile entry while the account can still claim a code.
class ReferralCodeScreen extends ConsumerStatefulWidget {
  const ReferralCodeScreen({
    super.key,
    required this.nextRoute,
    this.initialCode,
    this.initialSource,
    this.previewCouponSuccess = false,
  });

  final String nextRoute;
  final String? initialCode;
  final String? initialSource;

  /// Debug-only: open straight on the “coupon ready” success state.
  final bool previewCouponSuccess;

  @override
  ConsumerState<ReferralCodeScreen> createState() => _ReferralCodeScreenState();
}

class _ReferralCodeScreenState extends ConsumerState<ReferralCodeScreen> {
  late final TextEditingController _controller;
  String? _prefilledCode;
  String? _prefilledSource;
  bool _submitting = false;
  String? _error;
  ReferralClaimResult? _claimed;

  @override
  void initState() {
    super.initState();
    final pending = ref.read(pendingReferralProvider);
    _prefilledCode = normalizeReferralCode(widget.initialCode) ?? pending?.code;
    _prefilledSource = widget.initialSource ?? pending?.source;
    _controller = TextEditingController(text: _prefilledCode ?? '');
    _controller.addListener(_onTextChanged);
    if (widget.previewCouponSuccess) {
      _claimed = const ReferralClaimResult(
        couponPercent: 10,
        couponExpiresAt: null,
        offeringId: 'invite_10',
      );
    }
    unawaited(
      ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.referralCodeViewed,
        {AnalyticsParams.source: _prefilledSource ?? 'none'},
      ),
    );
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() => _error = null);
  }

  bool get _showsPrefilledHint =>
      _prefilledCode != null &&
      normalizeReferralCode(_controller.text) == _prefilledCode;

  Future<void> _submit() async {
    final code = normalizeReferralCode(_controller.text);
    if (code == null) {
      setState(() => _error = _errorMessage('invalid_code'));
      return;
    }
    final source = code == _prefilledCode && _prefilledSource != null
        ? _prefilledSource!
        : 'manual';

    setState(() {
      _submitting = true;
      _error = null;
    });

    final analytics = ref.read(analyticsServiceProvider);
    try {
      final result = await ref
          .read(referralRepositoryProvider)
          .claim(code: code, source: source);
      await _clearPending();
      unawaited(
        analytics.log(
          AnalyticsEvents.referralClaimed,
          {AnalyticsParams.source: source},
        ),
      );
      ref.invalidate(homeProfileProvider);
      ref.invalidate(referralOverviewProvider);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _claimed = result;
      });
    } on ReferralClaimException catch (e) {
      unawaited(
        analytics.log(
          AnalyticsEvents.referralClaimFailed,
          {AnalyticsParams.source: source, AnalyticsParams.reason: e.code},
        ),
      );
      if (e.code == 'already_claimed' || e.code == 'not_eligible') {
        await _clearPending();
        ref.invalidate(referralOverviewProvider);
      }
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = _errorMessage(e.code);
      });
    }
  }

  Future<void> _skip() async {
    unawaited(
      ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.referralSkipped,
        {AnalyticsParams.source: _prefilledSource ?? 'none'},
      ),
    );
    _leave();
  }

  Future<void> _clearPending() async {
    await ref.read(referralAttributionProvider).clearPending();
    ref.read(pendingReferralProvider.notifier).state = null;
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.nextRoute);
    }
  }

  void _openPlans() {
    context.push(MembershipRoutes.plansFor());
  }

  String _errorMessage(String code) {
    final locale = ref.read(contentLocaleProvider);
    switch (code) {
      case 'own_code':
        return ContentLocaleResolver.referralOwnCode(locale);
      case 'not_eligible':
        return ContentLocaleResolver.referralNotEligible(0, locale);
      case 'already_claimed':
        return ContentLocaleResolver.referralAlreadyClaimed(locale);
      case 'network':
        return ContentLocaleResolver.referralNetworkError(locale);
      default:
        return ContentLocaleResolver.referralCodeNotFound(locale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final claimed = _claimed;
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: claimed != null ? _buildSuccess(claimed) : _buildForm(),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final percent =
        ref.watch(referralOverviewProvider).valueOrNull?.inviteeCouponPercent ??
            10;
    final canSubmit =
        !_submitting && normalizeReferralCode(_controller.text) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0B5),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: const Color(0xFFE7CD71)),
            ),
            child: const Icon(Icons.local_activity_outlined,
                size: 45, color: Color(0xFF75541F)),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          ContentLocaleResolver.referralCodeTitle(locale),
          textAlign: TextAlign.center,
          style: AppTheme.h1(english: english, fontSize: 26),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          ContentLocaleResolver.referralCodeSubtitle(percent, locale),
          textAlign: TextAlign.center,
          style:
              AppTheme.body(english: english, color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: _controller,
          enabled: !_submitting,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-]')),
            LengthLimitingTextInputFormatter(16),
          ],
          style: AppTheme.latin(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal,
            letterSpacing: 2,
          ),
          decoration: InputDecoration(
            hintText: 'BANANA-XXXX',
            hintStyle: AppTheme.latin(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.cardBorder,
              letterSpacing: 2,
            ),
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            border: _border(AppColors.cardBorder),
            enabledBorder: _border(
              _showsPrefilledHint
                  ? AppColors.bananaYellow
                  : AppColors.cardBorder,
            ),
            focusedBorder: _border(AppColors.bananaYellow),
            disabledBorder: _border(AppColors.cardBorder),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_error != null)
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: AppTheme.caption(
              english: english,
              color: AppColors.listeningRed,
            ),
          )
        else if (_showsPrefilledHint)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 16,
                color: AppColors.accentGreen,
              ),
              const SizedBox(width: 6),
              Text(
                ContentLocaleResolver.referralCodeFromLink(locale),
                style: AppTheme.caption(
                  english: english,
                  color: AppColors.accentGreen,
                ),
              ),
            ],
          ),
        const Spacer(flex: 2),
        PrimaryButton(
          label: _submitting
              ? ContentLocaleResolver.referralCheckingCode(locale)
              : ContentLocaleResolver.referralUseCode(locale),
          enabled: canSubmit,
          onPressed: canSubmit ? _submit : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: _submitting ? null : _skip,
          child: Text(
            ContentLocaleResolver.referralSkipCode(locale),
            style: AppTheme.body(
              english: english,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccess(ReferralClaimResult claimed) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(child: _CouponTicket(percent: claimed.couponPercent)),
        const SizedBox(height: AppSpacing.md),
        Text(
          ContentLocaleResolver.referralClaimedTitle(
            claimed.couponPercent,
            locale,
          ),
          textAlign: TextAlign.center,
          style: AppTheme.h1(english: english, fontSize: 24),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          ContentLocaleResolver.referralClaimedBody(locale),
          textAlign: TextAlign.center,
          style:
              AppTheme.body(english: english, color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          ContentLocaleResolver.referralCouponReadyHint(locale),
          textAlign: TextAlign.center,
          style: AppTheme.caption(
            english: english,
            color: AppColors.textSecondary,
          ),
        ),
        const Spacer(flex: 2),
        PrimaryButton(
          label: ContentLocaleResolver.referralViewPlans(locale),
          onPressed: _openPlans,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: _leave,
          child: Text(
            ContentLocaleResolver.referralUseLater(locale),
            style: AppTheme.body(
              english: english,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: 2),
      );
}

class _CouponTicket extends StatelessWidget {
  const _CouponTicket({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: 280,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF1A7), Color(0xFFFFD747)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE8BF38)),
              boxShadow: const [
                BoxShadow(color: Color(0xFFE7D6A9), offset: Offset(0, 7)),
              ],
            ),
            child: Column(children: [
              const Text('BANANA ENGLISH · INVITE',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: Color(0xFF503A26))),
              Text(percent.toString() + '%',
                  style: const TextStyle(
                      fontSize: 62,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF503A26),
                      height: 1.1)),
              const Text('ส่วนลดสมาชิกครั้งแรก',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF503A26))),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(color: Color(0xFFAE894D), height: 1),
              ),
              const Text('ใช้กับ Pro หรือ Pro Max',
                  style: TextStyle(fontSize: 11, color: Color(0xFF755E3B))),
            ]),
          ),
          const Positioned(
              left: -10,
              child: CircleAvatar(
                  radius: 10, backgroundColor: AppColors.creamBackground)),
          const Positioned(
              right: -10,
              child: CircleAvatar(
                  radius: 10, backgroundColor: AppColors.creamBackground)),
        ],
      );
}
