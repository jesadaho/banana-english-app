import 'package:flutter/material.dart';

import '../../../../core/widgets/landing_cta_button.dart';

/// Mission result primary CTA — matches intro result [LandingCtaButton].
class SessionResultKeepGoingButton extends StatelessWidget {
  const SessionResultKeepGoingButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return LandingCtaButton(label: label, onPressed: onPressed);
  }
}
