abstract final class MembershipRoutes {
  static const offer = '/membership/early-bird';
  static const reserved = '/membership/early-bird/reserved';
  static const buy = '/membership/early-bird/buy';
  static const plans = '/membership/plans';

  /// 08 · Banana Pro Launch Offer paywall.
  static const proLaunch = '/membership/pro-launch';

  static String offerFor(String source) =>
      '$offer?source=${Uri.encodeQueryComponent(source)}';

  /// Defaults to Pro. When [proMax] is false the screen loads the paywall
  /// A/B default from the API unless [serverDefault] is false.
  ///
  /// [period] is `year1` / `month3` / `month1` — used to force a preview arm.
  static String plansFor({
    bool proMax = false,
    String? source,
    String? period,
    bool? serverDefault,
  }) {
    final plan = proMax ? 'max' : 'pro';
    final useServer = serverDefault ?? !proMax;
    final buf = StringBuffer('$plans?plan=$plan&serverDefault=${useServer ? '1' : '0'}');
    if (period != null) buf.write('&period=$period');
    if (source != null) {
      buf.write('&source=${Uri.encodeQueryComponent(source)}');
    }
    return buf.toString();
  }
}
