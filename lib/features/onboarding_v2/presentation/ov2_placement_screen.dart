import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../landing/presentation/widgets/ai_policy_dialog.dart';
import '../data/onboarding_v2_actions.dart';
import '../domain/onboarding_version.dart';
import 'widgets/ov2_widgets.dart';

/// Starts the Teacher John placement interview (same interactive scenario
/// engine as the Foundation finale). Scoring happens when the chat ends.
class Ov2PlacementScreen extends ConsumerStatefulWidget {
  const Ov2PlacementScreen({
    super.key,
    this.fromGrowth = false,
    this.fromDebug = false,
  });

  final bool fromGrowth;
  final bool fromDebug;

  @override
  ConsumerState<Ov2PlacementScreen> createState() =>
      _Ov2PlacementScreenState();
}

class _Ov2PlacementScreenState extends ConsumerState<Ov2PlacementScreen> {
  @override
  void initState() {
    super.initState();
    OnboardingV2Actions.logStep(ref, 'placement');
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.placementTestStarted,
      {
        AnalyticsParams.source: widget.fromDebug
            ? 'debug'
            : widget.fromGrowth
                ? 'growth'
                : OnboardingVersion.v2.key,
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final accepted = await ensureAiPolicyAccepted(
        context,
        prefs: ref.read(sharedPreferencesProvider),
      );
      if (!mounted) return;
      if (!accepted) {
        if (widget.fromDebug) {
          context.go('/settings');
        } else if (widget.fromGrowth) {
          context.go('/journey');
        } else {
          context.go(OnboardingV2Routes.path);
        }
        return;
      }
      final t = DateTime.now().millisecondsSinceEpoch;
      final from = widget.fromDebug
          ? 'debug'
          : widget.fromGrowth
              ? 'growth'
              : 'onboarding-v2';
      context.pushReplacement(
        '/chat/scenario/${OnboardingV2Routes.placementScenarioId}'
        '?from=$from&t=$t',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Ov2Scaffold(
      showTopBar: false,
      body: Center(
        child: CircularProgressIndicator(color: AppColors.headingBrown),
      ),
    );
  }
}
