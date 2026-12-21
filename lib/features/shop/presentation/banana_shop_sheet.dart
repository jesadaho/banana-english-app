import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/analytics/app_error_reporter.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/config/revenue_cat_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/purchase_service.dart';
import '../../membership/presentation/purchase_sign_in_page.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../domain/banana_shop_catalog.dart';

Future<void> showBananaShopSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => const BananaShopSheet(),
  );
}

class BananaShopSheet extends ConsumerStatefulWidget {
  const BananaShopSheet({super.key});

  @override
  ConsumerState<BananaShopSheet> createState() => _BananaShopSheetState();
}

class _BananaShopSheetState extends ConsumerState<BananaShopSheet> {
  List<BananaShopPack> _packs = const [];
  bool _loading = true;

  /// Buy stays disabled until packs load and the silent restore settles.
  bool _ready = false;
  bool _restoring = false;
  String? _purchasingProductId;
  String? _notice;
  Timer? _noticeTimer;
  final List<String> _debugLines = [];
  final AudioPlayer _sfxPlayer = AudioPlayer();

  @override
  void dispose() {
    _noticeTimer?.cancel();
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }

  void _appendDebug(String line) {
    debugPrint('[BananaShop] $line');
    _debugLines.add(line);
    while (_debugLines.length > 50) {
      _debugLines.removeAt(0);
    }
    if (!mounted || !ref.read(chatDebugLogsProvider)) return;
    setState(() {});
  }

  void _replaceDebug(List<String> lines) {
    _debugLines
      ..clear()
      ..addAll(lines);
    if (!mounted || !ref.read(chatDebugLogsProvider)) return;
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadPacks());
  }

  Future<void> _loadPacks() async {
    setState(() => _loading = true);
    List<BananaShopCatalogEntry> catalog = BananaShopCatalog.fallback;
    try {
      catalog = await ref.read(purchaseRepositoryProvider).fetchCatalog();
      _appendDebug(
        'catalog ${catalog.map((pack) => '${pack.productId}:${pack.bananas}').join(', ')}',
      );
    } catch (e) {
      _appendDebug('catalog fallback: $e');
    }
    if (ref.read(useMockProvider) || kIsWeb) {
      _appendDebug(
        kIsWeb && !ref.read(useMockProvider)
            ? 'web preview → Buy visual only'
            : 'USE_MOCK → Buy enabled',
      );
      if (!mounted) return;
      setState(() {
        _packs = catalog
            .map(
              (entry) => BananaShopPack(
                productId: entry.productId,
                bananas: entry.bananas,
                priceLabel: entry.fallbackPrice,
                isBestValue: entry.isBestValue,
                purchasable: true,
              ),
            )
            .toList();
        _loading = false;
        _ready = true;
      });
      return;
    }
    final key = RevenueCatConfig.platformApiKey ?? '';
    final keyKind = key.contains('_') ? key.split('_').first : '(none)';
    _appendDebug(
      'loadPacks RC configured=${RevenueCatConfig.isConfigured} keyKind=$keyKind',
    );
    final result =
        await ref.read(purchaseServiceProvider).fetchPacks(catalog: catalog);
    if (!mounted) return;
    _replaceDebug(result.debugLines);
    setState(() {
      _packs = result.packs;
      _loading = false;
    });
    try {
      await _restorePurchases(silent: true);
    } finally {
      if (mounted) setState(() => _ready = true);
    }
  }

  /// The sheet sits above the app Scaffold, so SnackBars would render hidden
  /// behind it; show feedback inside the sheet instead.
  void _showNotice(String message) {
    if (!mounted) return;
    _noticeTimer?.cancel();
    setState(() => _notice = message);
    _noticeTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  String _sessionFailedMessage() {
    return ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider))
        ? 'Could not start a purchase session. Try again.'
        : 'เริ่มเซสชันซื้อไม่สำเร็จ ลองอีกครั้ง';
  }

  /// Ensure RevenueCat identity before IAP. Guests must be able to buy without
  /// signing in (App Store rule): a Firebase guest session is tried, and
  /// without one purchases are filed under `guest_<anonymousId>`.
  Future<bool> _ensurePurchaseSession({bool quiet = false}) async {
    if (ref.read(useMockProvider) || kIsWeb) return true;
    try {
      try {
        await ref.read(authServiceProvider).bootstrap();
      } catch (e) {
        _appendDebug('firebase guest session unavailable: $e');
      }
      await syncPurchaseIdentity(ref);
      return true;
    } catch (e) {
      _appendDebug('purchase session failed: $e');
      if (!quiet) {
        final message = _sessionFailedMessage();
        AppErrorReporter.shown('shop', message: message);
        _showNotice(message);
      }
      return false;
    }
  }

  Future<void> _restorePurchases({bool silent = false}) async {
    if (ref.read(useMockProvider) || kIsWeb) return;
    if (_restoring || _purchasingProductId != null) return;
    if (!RevenueCatConfig.isConfigured) return;

    if (!await _ensurePurchaseSession(quiet: silent)) return;

    setState(() => _restoring = true);
    _appendDebug('restore start');
    try {
      await syncPurchaseIdentity(ref);
      final pending =
          await ref.read(purchaseServiceProvider).completedPackPurchases();
      _replaceDebug(ref.read(purchaseServiceProvider).lastDebugLines);
      if (pending.isEmpty) {
        _appendDebug('restore: no store transactions');
        if (!silent) {
          _showNotice(
            ContentLocaleResolver.bananaShopRestoreNone(
              ref.read(contentLocaleProvider),
            ),
          );
        }
        return;
      }

      PurchaseClaimResult? lastGranted;
      var newlyGranted = 0;
      for (final purchase in pending) {
        _appendDebug(
          'restore claim ${purchase.productId} tx=${purchase.storeTransactionId}',
        );
        final claim = await _claimPurchase(
          productId: purchase.productId,
          storeTransactionId: purchase.storeTransactionId,
        );
        _appendDebug(
          'restore claim OK +${claim.bananasGranted} already=${claim.alreadyClaimed}',
        );
        if (!claim.alreadyClaimed) {
          newlyGranted += claim.bananasGranted;
          lastGranted = claim;
        } else {
          lastGranted ??= claim;
        }
      }

      if (lastGranted != null) {
        final prefs = ref.read(sharedPreferencesProvider);
        await prefs.setInt(
          AppConstants.bananaBalanceKey,
          lastGranted.bananaBalance,
        );
        ref.invalidate(userProfileProvider);
      }

      if (!mounted || lastGranted == null) return;
      if (newlyGranted > 0) {
        await _showSuccessSheet(
          bananasGranted: newlyGranted,
          newBalance: lastGranted.bananaBalance,
        );
      } else if (!silent) {
        _showNotice(
          ContentLocaleResolver.bananaShopPurchaseSuccess(
            lastGranted.bananasGranted,
            ref.read(contentLocaleProvider),
          ),
        );
      }
    } catch (e, st) {
      _appendDebug('restore FAILED: $e');
      debugPrint('[BananaShop] restore stack:\n$st');
      if (!silent) {
        _showNotice(
          ContentLocaleResolver.bananaShopVerifyFailed(
            ref.read(contentLocaleProvider),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  static const _claimAttempts = 3;

  Future<PurchaseClaimResult> _claimPurchase({
    required String productId,
    required String storeTransactionId,
  }) async {
    Object? lastError;
    for (var attempt = 1; attempt <= _claimAttempts; attempt++) {
      try {
        _appendDebug(
          'claim attempt $attempt/$_claimAttempts tx=$storeTransactionId',
        );
        final claim = await ref.read(purchaseRepositoryProvider).claimPurchase(
              productId: productId,
              storeTransactionId: storeTransactionId,
              platform: defaultTargetPlatform.name,
            );
        if (attempt > 1) {
          _appendDebug('claim succeeded on retry $attempt');
        }
        return claim;
      } catch (e) {
        lastError = e;
        final retryable = _isRetryableClaimError(e);
        _appendDebug(
          'claim attempt $attempt failed retryable=$retryable: $e',
        );
        if (!retryable || attempt >= _claimAttempts) rethrow;
        final delay = Duration(seconds: attempt * 2);
        _appendDebug('claim retry in ${delay.inSeconds}s');
        await Future<void>.delayed(delay);
      }
    }
    throw lastError!;
  }

  bool _isRetryableClaimError(Object error) {
    if (error is! DioException) return false;
    final status = error.response?.statusCode;
    if (status == 502) return true;
    if (status == 400) {
      final data = error.response?.data;
      final message = data is Map ? '${data['message']}'.toLowerCase() : '';
      return message.contains('verified') || message.contains('verify');
    }
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError ||
        error.response == null;
  }

  Future<void> _buy(BananaShopPack pack) async {
    if (kIsWeb && !ref.read(useMockProvider)) {
      _appendDebug('buy ignored: web preview');
      _showNotice('พรีวิวบนเว็บ — ซื้อจริงได้ในแอป');
      return;
    }
    if (!_ready || _purchasingProductId != null || _restoring) {
      _appendDebug('buy ignored: already purchasing');
      return;
    }
    final locale = ref.read(contentLocaleProvider);
    if (!pack.purchasable) {
      _appendDebug(
        'buy blocked: ${pack.productId} not purchasable (no RC package)',
      );
      _showNotice(ContentLocaleResolver.bananaShopNotConfigured(locale));
      return;
    }
    final proceed = await confirmPurchaseSignIn(context, ref);
    if (!proceed || !mounted) return;
    setState(() => _purchasingProductId = pack.productId);
    _appendDebug('buy start ${pack.productId}');

    try {
      if (!ref.read(useMockProvider) && !await _ensurePurchaseSession()) {
        return;
      }
      late PurchaseClaimResult claim;
      if (ref.read(useMockProvider)) {
        claim = await ref.read(purchaseRepositoryProvider).claimPurchase(
              productId: pack.productId,
              storeTransactionId:
                  'mock-${DateTime.now().millisecondsSinceEpoch}',
            );
      } else {
        final purchase = await ref
            .read(purchaseServiceProvider)
            .purchasePack(pack.productId);
        _replaceDebug(ref.read(purchaseServiceProvider).lastDebugLines);
        try {
          await ref.read(purchaseRepositoryProvider).recordStorePaid(
                productId: purchase.productId,
                storeTransactionId: purchase.storeTransactionId,
                platform: defaultTargetPlatform.name,
              );
          _appendDebug('store_paid logged tx=${purchase.storeTransactionId}');
        } catch (e) {
          _appendDebug('store_paid log failed: $e');
        }
        _appendDebug('claim start tx=${purchase.storeTransactionId}');
        claim = await _claimPurchase(
          productId: purchase.productId,
          storeTransactionId: purchase.storeTransactionId,
        );
        _appendDebug(
          'claim OK +${claim.bananasGranted} balance=${claim.bananaBalance} '
          'already=${claim.alreadyClaimed}',
        );
      }

      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setInt(
        AppConstants.bananaBalanceKey,
        claim.bananaBalance,
      );
      ref.invalidate(userProfileProvider);

      if (!mounted) return;
      await _showSuccessSheet(
        bananasGranted: claim.bananasGranted,
        newBalance: claim.bananaBalance,
      );
    } on PurchaseCancelledException {
      _appendDebug('buy cancelled by user');
    } catch (e, st) {
      _replaceDebug(ref.read(purchaseServiceProvider).lastDebugLines);
      _appendDebug('FAILED: $e');
      debugPrint('[BananaShop] UI purchase/claim stack:\n$st');
      final verifyFailed = e is DioException &&
          (e.response?.statusCode == 400 || e.response?.statusCode == 502);
      _showNotice(
        !RevenueCatConfig.isConfigured
            ? ContentLocaleResolver.bananaShopNotConfigured(locale)
            : verifyFailed
                ? ContentLocaleResolver.bananaShopVerifyFailed(locale)
                : ContentLocaleResolver.bananaShopPurchaseFailed(locale),
      );
    } finally {
      if (mounted) setState(() => _purchasingProductId = null);
    }
  }

  Future<void> _showSuccessSheet({
    required int bananasGranted,
    required int newBalance,
  }) async {
    final locale = ref.read(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;

    unawaited(playCorrectSuccessSfx(_sfxPlayer));
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(sheetContext).bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.missionCompletedGreen,
                size: 64,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                ContentLocaleResolver.bananaShopPurchaseSuccess(
                  bananasGranted,
                  locale,
                ),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                ContentLocaleResolver.bananaTicketsYouHave(newBalance, locale),
                style: textStyle(
                  fontSize: 16,
                  color: AppColors.mutedGray,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: ContentLocaleResolver.bananaShopDone(locale),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;
    final showDebug = ref.watch(chatDebugLogsProvider);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    const cream = Color(0xFFFFF8EE);

    return Container(
      decoration: const BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                          child: Image.asset(
                            'assets/images/shop/coffee_support_hero.jpg',
                            width: double.infinity,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.18),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.of(context).pop(),
                              child: const SizedBox(
                                width: 36,
                                height: 36,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_notice != null) ...[
                            _NoticeBanner(
                              message: _notice!,
                              textStyle: textStyle,
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppSpacing.xl,
                              ),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else ...[
                            for (final pack in _packs) ...[
                              _SupportPackCard(
                                pack: pack,
                                locale: locale,
                                textStyle: textStyle,
                              ),
                              const SizedBox(height: 16),
                              _CoffeeCtaButton(
                                bananas: pack.bananas,
                                locale: locale,
                                busy: _purchasingProductId == pack.productId,
                                enabled: _ready &&
                                    pack.purchasable &&
                                    !_restoring &&
                                    _purchasingProductId == null,
                                onPressed: () => unawaited(_buy(pack)),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: !_ready ||
                                        _restoring ||
                                        _purchasingProductId != null
                                    ? null
                                    : () => unawaited(
                                          _restorePurchases(silent: false),
                                        ),
                                child: _restoring
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.mutedGray,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            ContentLocaleResolver
                                                .bananaShopRestoreCta(locale),
                                            textAlign: TextAlign.center,
                                            style: textStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.mutedGray,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Text(
                                        ContentLocaleResolver
                                            .bananaShopRestoreCta(locale),
                                        textAlign: TextAlign.center,
                                        style: textStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.mutedGray,
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 20),
                            ],
                            if (_packs.isEmpty)
                              Text(
                                ContentLocaleResolver.bananaShopNotConfigured(
                                  locale,
                                ),
                                textAlign: TextAlign.center,
                                style: AppTheme.caption(english: isEn),
                              ),
                            if (!RevenueCatConfig.isConfigured &&
                                !ref.watch(useMockProvider) &&
                                !kIsWeb) ...[
                              Text(
                                ContentLocaleResolver.bananaShopNotConfigured(
                                  locale,
                                ),
                                textAlign: TextAlign.center,
                                style: AppTheme.caption(english: isEn),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            _SupportBenefitsRow(locale: locale),
                          ],
                          if (showDebug && _debugLines.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            _DebugLogPanel(lines: _debugLines),
                          ],
                          SizedBox(height: 16 + bottomInset),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({required this.message, required this.textStyle});

  final String message;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.white,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: textStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DebugLogPanel extends StatelessWidget {
  const _DebugLogPanel({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 160,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'DEBUG (TestFlight)',
            style: AppTheme.latin(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.bananaYellow,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              child: SelectableText(
                lines.join('\n'),
                style: AppTheme.latin(
                  fontSize: 10,
                  height: 1.35,
                  color: const Color(0xFFE8E8E8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportPackCard extends StatelessWidget {
  const _SupportPackCard({
    required this.pack,
    required this.locale,
    required this.textStyle,
  });

  final BananaShopPack pack;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0E6C8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/home/banana_icon.webp',
            width: 64,
            height: 64,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => Text('🍌', style: AppTheme.emoji(40)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pack.bananas}',
                  style: AppTheme.latin(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                    height: 1,
                  ),
                ),
                Text(
                  'Banana Tickets',
                  style: AppTheme.latin(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ContentLocaleResolver.bananaShopSupportBlurb(
                    pack.bananas,
                    locale,
                  ),
                  style: textStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.textBody,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            pack.priceLabel,
            style: AppTheme.latin(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _CoffeeCtaButton extends StatelessWidget {
  const _CoffeeCtaButton({
    required this.bananas,
    required this.locale,
    required this.busy,
    required this.enabled,
    required this.onPressed,
  });

  final int bananas;
  final ContentLocale locale;
  final bool busy;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final canTap = enabled && !busy;
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: canTap ? onPressed : null,
        style: ElevatedButton.styleFrom(
          // Keep yellow while loading so the spinner stays visible.
          backgroundColor:
              busy || enabled ? AppColors.landingYellow : AppColors.cardBorder,
          foregroundColor:
              busy || enabled ? AppColors.charcoal : AppColors.mutedGray,
          disabledBackgroundColor:
              busy ? AppColors.landingYellow : AppColors.cardBorder,
          disabledForegroundColor:
              busy ? AppColors.charcoal : AppColors.mutedGray,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        child: busy
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.charcoal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      english ? 'Processing…' : 'กำลังดำเนินการ…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('☕', style: AppTheme.emoji(20)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      ContentLocaleResolver.bananaShopCoffeeCta(
                        bananas,
                        locale,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right_rounded, size: 22),
                ],
              ),
      ),
    );
  }
}

class _SupportBenefitsRow extends StatelessWidget {
  const _SupportBenefitsRow({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final items = [
      (
        Icons.favorite_rounded,
        ContentLocaleResolver.bananaShopBenefitLessons(locale),
      ),
      (
        Icons.trending_up_rounded,
        ContentLocaleResolver.bananaShopBenefitLongTerm(locale),
      ),
      (
        Icons.sentiment_satisfied_alt_rounded,
        ContentLocaleResolver.bananaShopBenefitThanks(locale),
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                Icon(items[i].$1, size: 22, color: AppColors.charcoal),
                const SizedBox(height: 8),
                Text(
                  items[i].$2,
                  textAlign: TextAlign.center,
                  style: (english ? AppTheme.latin : AppTheme.thai)(
                    fontSize: 11,
                    height: 1.35,
                    color: AppColors.textBody,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
