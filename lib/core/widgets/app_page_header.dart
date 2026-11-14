import 'package:flutter/material.dart';

import '../config/content_locale.dart';
import '../theme/app_breakpoints.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'currency_chip_row.dart';
import 'user_avatar.dart';
import '../../domain/entities/entities.dart';

/// Shared layout metrics for main tab page headers.
abstract final class AppPageHeaderMetrics {
  static const topPadding = AppSpacing.md;
  static const titleFontSize = 24.0;
  static const subtitleFontSize = 13.0;
  static const subtitleSpacing = AppSpacing.xs;

  static double horizontalPaddingOf(BuildContext context) =>
      AppPageLayout.of(context).pagePadding;

  static EdgeInsets pagePaddingOf(BuildContext context) {
    final h = horizontalPaddingOf(context);
    return EdgeInsets.fromLTRB(h, topPadding, h, AppSpacing.lg);
  }

  static EdgeInsets pagePaddingWithBottomExtraOf(BuildContext context) {
    final h = horizontalPaddingOf(context);
    return EdgeInsets.fromLTRB(h, topPadding, h, AppSpacing.xxl);
  }
}

/// Unified page header for main shell tabs.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader._({
    required this.locale,
    required this.bananaBalance,
    required this.bananaSeedBalance,
    this.title,
    this.subtitle,
    this.userName,
    this.underName,
    this.headerTrailing,
    this.onProfileTap,
    this.onBananaTap,
    this.onSeedTap,
    this.onNotificationTap,
    this.unreadNotificationCount = 0,
    this.subscription = SubscriptionStatus.free,
    this.onSubscriptionTap,
    this.bananaChipWrap,
    this.trailingAction,
    this.showCurrency = true,
  });

  factory AppPageHeader.home({
    required ContentLocale locale,
    required String userName,
    required int bananaBalance,
    required int bananaSeedBalance,
    Widget? underName,
    Widget? headerTrailing,
    VoidCallback? onProfileTap,
    VoidCallback? onBananaTap,
    VoidCallback? onSeedTap,
    VoidCallback? onNotificationTap,
    int unreadNotificationCount = 0,
    SubscriptionStatus subscription = SubscriptionStatus.free,
    VoidCallback? onSubscriptionTap,
    Widget Function(Widget child)? bananaChipWrap,
  }) {
    return AppPageHeader._(
      locale: locale,
      userName: userName,
      underName: underName,
      headerTrailing: headerTrailing,
      bananaBalance: bananaBalance,
      bananaSeedBalance: bananaSeedBalance,
      onProfileTap: onProfileTap,
      onBananaTap: onBananaTap,
      onSeedTap: onSeedTap,
      onNotificationTap: onNotificationTap,
      unreadNotificationCount: unreadNotificationCount,
      subscription: subscription,
      onSubscriptionTap: onSubscriptionTap,
      bananaChipWrap: bananaChipWrap,
    );
  }

  factory AppPageHeader.title({
    required ContentLocale locale,
    required String title,
    required int bananaBalance,
    required int bananaSeedBalance,
    String? subtitle,
    VoidCallback? onBananaTap,
    VoidCallback? onSeedTap,
    SubscriptionStatus subscription = SubscriptionStatus.free,
    Widget? trailingAction,
    bool showCurrency = true,
  }) {
    return AppPageHeader._(
      locale: locale,
      title: title,
      showCurrency: showCurrency,
      subtitle: subtitle,
      bananaBalance: bananaBalance,
      bananaSeedBalance: bananaSeedBalance,
      onBananaTap: onBananaTap,
      onSeedTap: onSeedTap,
      subscription: subscription,
      trailingAction: trailingAction,
    );
  }

  final ContentLocale locale;
  final int bananaBalance;
  final int bananaSeedBalance;
  final String? title;
  final String? subtitle;
  final String? userName;
  final Widget? underName;
  final Widget? headerTrailing;
  final VoidCallback? onProfileTap;
  final VoidCallback? onBananaTap;
  final VoidCallback? onSeedTap;
  final VoidCallback? onNotificationTap;
  final int unreadNotificationCount;
  final SubscriptionStatus subscription;
  final VoidCallback? onSubscriptionTap;
  final Widget Function(Widget child)? bananaChipWrap;

  /// Rightmost header action; hides the banana chip on phones.
  final Widget? trailingAction;

  /// False = no banana / gem chips (Me page).
  final bool showCurrency;

  bool get _isHome => userName != null;

  TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) get _textStyle =>
      ContentLocaleResolver.isEnglish(locale) ? AppTheme.latin : AppTheme.thai;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _isHome ? _buildHomeLeading() : _buildTitle()),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (showCurrency)
                    CurrencyChipRow(
                      bananaBalance: bananaBalance,
                      bananaSeedBalance: bananaSeedBalance,
                      onBananaTap: onBananaTap,
                      onSeedTap: onSeedTap,
                      showBanana: !subscription.isProMax &&
                          (trailingAction == null ||
                              AppBreakpoints.isTablet(context)),
                      bananaChipWrap: bananaChipWrap,
                    ),
                    if (onNotificationTap != null) ...[
                      const SizedBox(width: 6),
                      _NotificationBellButton(
                        unreadCount: unreadNotificationCount,
                        onTap: onNotificationTap!,
                      ),
                    ],
                    if (trailingAction != null) ...[
                      const SizedBox(width: 6),
                      trailingAction!,
                    ],
                  ],
                ),
                if (headerTrailing != null) ...[
                  const SizedBox(height: 6),
                  headerTrailing!,
                ],
              ],
            ),
          ],
        ),
        if (!_isHome && subtitle != null) ...[
          const SizedBox(height: AppPageHeaderMetrics.subtitleSpacing),
          Text(
            subtitle!,
            style: _textStyle(
              fontSize: AppPageHeaderMetrics.subtitleFontSize,
              fontWeight: AppTheme.captionWeight,
              color: AppTheme.captionColor,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTitle() {
    return Text(
      title!,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _textStyle(
        fontSize: AppPageHeaderMetrics.titleFontSize,
        fontWeight: AppTheme.heroHeaderWeight,
        color: AppTheme.h1Color,
        height: 1.25,
      ).copyWith(
          letterSpacing:
              ContentLocaleResolver.isEnglish(locale) ? -0.3 : -0.15),
    );
  }

  Widget _buildHomeLeading() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onProfileTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              _TierAvatar(
                tier: subscription.tier,
                onTap: subscription.tier == SubscriptionTier.free
                    ? onProfileTap
                    : onSubscriptionTap,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      userName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _textStyle(
                        fontSize: AppPageHeaderMetrics.titleFontSize,
                        fontWeight: AppTheme.heroHeaderWeight,
                        color: AppTheme.h1Color,
                        height: 1.25,
                      ).copyWith(
                        letterSpacing: ContentLocaleResolver.isEnglish(locale)
                            ? -0.3
                            : -0.15,
                      ),
                    ),
                    if (subscription.tier != SubscriptionTier.free) ...[
                      const SizedBox(height: 4),
                      _TierBadge(
                        tier: subscription.tier,
                        onTap: onSubscriptionTap,
                      ),
                    ],
                    if (underName != null) ...[
                      const SizedBox(height: 4),
                      underName!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
    required this.unreadCount,
    required this.onTap,
  });

  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(
            Icons.notifications_outlined,
            size: CurrencyChipRow.iconSize,
            color: AppColors.charcoal,
          ),
        ),
      ),
    );

    if (unreadCount <= 0) return button;

    return Badge(
      label: Text(
        unreadCount > 9 ? '9+' : '$unreadCount',
        style: AppTheme.latin(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: AppColors.white,
        ),
      ),
      backgroundColor: AppColors.accentGreen,
      child: button,
    );
  }
}

class _TierAvatar extends StatelessWidget {
  const _TierAvatar({required this.tier, this.onTap});

  final SubscriptionTier tier;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Pro = solid blue, Pro Max = gold gradient.
    final ring = switch (tier) {
      SubscriptionTier.pro => const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.proBlue,
        ),
      SubscriptionTier.proMax => const BoxDecoration(
          shape: BoxShape.circle,
          gradient: _proMaxRingGradient,
        ),
      SubscriptionTier.free => null,
    };
    // White disc: keeps the header neutral next to colored map nodes.
    final avatar = UserAvatar(size: 48, plainBackground: true);
    final framed = ring == null
        ? avatar
        : Container(
            padding: const EdgeInsets.all(2.5),
            decoration: ring,
            child: avatar,
          );
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: framed,
    );
  }
}


const _proMaxRingGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFB84D), Color(0xFFFFDC63), Color(0xFFFFF09B)],
);

class _TierBadge extends StatelessWidget {
  const _TierBadge({required this.tier, this.onTap});

  final SubscriptionTier tier;
  final VoidCallback? onTap;

  static const _proGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF4B8FFF), Color(0xFF7BB6FF)],
  );
  static const _proMaxGold = Color(0xFFF5CE47);
  static const _proMaxBlack = Color(0xFF171717);

  @override
  Widget build(BuildContext context) {
    final proMax = tier == SubscriptionTier.proMax;
    const radius = BorderRadius.all(Radius.circular(99));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: proMax ? null : _proGradient,
            color: proMax ? _proMaxBlack : null,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: proMax
                      ? const _BadgeCrown(size: 12, color: _proMaxGold)
                      : const Icon(
                          Icons.auto_awesome,
                          size: 12,
                          color: Colors.white,
                        ),
                ),
                Text(
                  proMax ? 'PRO MAX' : 'PRO',
                  style: AppTheme.latin(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    color: proMax ? _proMaxGold : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeCrown extends StatelessWidget {
  const _BadgeCrown({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 0.85),
      painter: _BadgeCrownPainter(color),
    );
  }
}

class _BadgeCrownPainter extends CustomPainter {
  const _BadgeCrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final crown = Path()
      ..moveTo(w * 0.08, h * 0.78)
      ..lineTo(w * 0.06, h * 0.36)
      ..lineTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.72, h * 0.52)
      ..lineTo(w * 0.94, h * 0.36)
      ..lineTo(w * 0.92, h * 0.78)
      ..close();
    canvas.drawPath(crown, paint);
    canvas.drawRRect(
      RRect.fromLTRBR(
        w * 0.08,
        h * 0.74,
        w * 0.92,
        h * 0.92,
        Radius.circular(w * 0.08),
      ),
      paint,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.12), w * 0.08, paint);
    canvas.drawCircle(Offset(w * 0.06, h * 0.34), w * 0.07, paint);
    canvas.drawCircle(Offset(w * 0.94, h * 0.34), w * 0.07, paint);
  }

  @override
  bool shouldRepaint(covariant _BadgeCrownPainter oldDelegate) =>
      oldDelegate.color != color;
}
