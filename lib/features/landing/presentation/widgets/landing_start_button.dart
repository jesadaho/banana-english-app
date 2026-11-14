import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/widgets/landing_cta_button.dart';

class LandingStartButton extends ConsumerWidget {
  const LandingStartButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    return LandingCtaButton(
      label: ContentLocaleResolver.landingStartCta(locale),
      onPressed: onPressed,
    );
  }
}
