import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../domain/rate_app.dart';

/// First 5★ store-rating interstitial (separate from the feedback prompt).
///
/// Entering this screen marks [rate_app_prompted] so we do not loop.
/// Skip / close still goes to Result.
class StoreRatingScreen extends ConsumerStatefulWidget {
  const StoreRatingScreen({
    super.key,
    this.nextRoute,
  });

  final String? nextRoute;

  @override
  ConsumerState<StoreRatingScreen> createState() => _StoreRatingScreenState();
}

class _StoreRatingScreenState extends ConsumerState<StoreRatingScreen> {
  bool _busy = false;
  bool _markedAsked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _markAsked());
  }

  Future<void> _markAsked() async {
    if (_markedAsked || !mounted) return;
    _markedAsked = true;
    await markRateAppAsked(ref.read(sharedPreferencesProvider));
  }

  void _leave() {
    goPendingResultLocation(context, ref, next: widget.nextRoute);
  }

  Future<void> _rate() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _markAsked();
    final shown = await requestNativeInAppReview();
    if (!shown) {
      await openAppStoreListing();
    }
    if (!mounted) return;
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: _busy ? null : _leave,
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.charcoal,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg + bottomInset,
                  ),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/rate_app/rate_hero.webp',
                        height: 180,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox(
                          height: 120,
                          child: Center(
                            child: Text('⭐', style: TextStyle(fontSize: 64)),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        ContentLocaleResolver.rateAppPromptAsk(locale),
                        textAlign: TextAlign.center,
                        style: StandaloneFlowTypography.title(english: isEn),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      PrimaryButton(
                        label: ContentLocaleResolver.rateAppPromptPrimaryCta(
                          locale,
                        ),
                        enabled: !_busy,
                        onPressed: () => unawaited(_rate()),
                        leading: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.mutedGray,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: _busy ? null : _leave,
                        child: Text(
                          ContentLocaleResolver.rateAppPromptSecondaryCta(
                            locale,
                          ),
                          style: AppTheme.caption(english: isEn).copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
