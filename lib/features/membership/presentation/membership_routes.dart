abstract final class MembershipRoutes {
  static const offer = '/membership/early-bird';
  static const reserved = '/membership/early-bird/reserved';
  static const buy = '/membership/early-bird/buy';
  static const plans = '/membership/plans';

  static String offerFor(String source) =>
      '$offer?source=${Uri.encodeQueryComponent(source)}';

  static String plansFor({bool proMax = true}) =>
      '$plans?plan=${proMax ? 'max' : 'pro'}';
}
