import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/app_icon_switcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../domain/gem_shop_catalog.dart';
import 'gem_shop_confirm_sheet.dart';

class GemShopAppIconScreen extends ConsumerStatefulWidget {
  const GemShopAppIconScreen({super.key, this.initialIconId});

  final String? initialIconId;

  @override
  ConsumerState<GemShopAppIconScreen> createState() =>
      _GemShopAppIconScreenState();
}

class _GemShopAppIconScreenState extends ConsumerState<GemShopAppIconScreen> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    final initialIconId = widget.initialIconId;
    _selected = GemShopCatalog.appIcons.any((item) => item.sku == initialIconId)
        ? initialIconId!
        : GemShopCatalog.appIconSenseiB.sku;
  }

  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final text = english ? AppTheme.latin : AppTheme.thai;
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final balance = profile?.bananaSeedBalance ??
        ref.watch(homeProfileProvider).bananaSeedBalance;
    final unlocked = {
      GemShopCatalog.appIconClassic.sku,
      ...?profile?.unlockedAppIconIds,
    };
    final active = profile?.activeAppIconId?.trim().isNotEmpty == true
        ? profile!.activeAppIconId!
        : GemShopCatalog.appIconClassic.sku;
    final selectedItem = GemShopCatalog.appIcons.firstWhere(
      (i) => i.sku == _selected,
      orElse: () => GemShopCatalog.appIconClassic,
    );
    final owned = unlocked.contains(_selected);
    final isActive = active == _selected;

    String cta;
    if (isActive) {
      cta = english ? 'In use' : 'กำลังใช้อยู่';
    } else if (owned) {
      cta = english ? 'Use this icon' : 'ใช้ไอคอนนี้';
    } else {
      cta = english
          ? 'Unlock for ${selectedItem.price} Gems'
          : 'ปลดล็อกด้วย ${selectedItem.price} Gems';
    }

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.chevron_left_rounded, size: 28),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFECE4DA)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'App Icon',
                      style: text(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF593E35),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F8FD),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: const Color(0xFFDEEDF8)),
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/home/gem_icon.webp',
                          width: 17,
                          height: 17,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$balance',
                          style: AppTheme.latin(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF15527D),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(8, 20, 8, 24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF0F8),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFDCE5F0)),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.asset(
                            selectedItem.assetPath!,
                            width: 88,
                            height: 88,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Banana English',
                          style: AppTheme.latin(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...GemShopCatalog.appIcons.map((item) {
                    final itemOwned = unlocked.contains(item.sku);
                    final itemActive = active == item.sku;
                    final selected = _selected == item.sku;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color:
                            selected ? const Color(0xFFF0F5FB) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () => setState(() => _selected = item.sku),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? const Color(0xFF9ABAD9)
                                    : const Color(0xFFECE4DA),
                              ),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.asset(
                                    item.assetPath!,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name(english: english),
                                        style: text(
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF593E35),
                                        ),
                                      ),
                                      Text(
                                        itemActive
                                            ? (english
                                                ? 'In use'
                                                : 'กำลังใช้อยู่')
                                            : item.description(
                                                english: english),
                                        style: text(
                                          fontSize: 12,
                                          color: const Color(0xFF75645C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!itemOwned)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    constraints:
                                        const BoxConstraints(minHeight: 24),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEDF6FF),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.asset(
                                          'assets/images/home/gem_icon.webp',
                                          width: 14,
                                          height: 14,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${item.price}',
                                          style: AppTheme.latin(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF15527D),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  // Same primary button as the Gem Shop confirm sheet.
                  PrimaryButton(
                    label: cta,
                    enabled: !isActive && !_busy,
                    onPressed: () => _onAction(
                      selectedItem,
                      owned: owned,
                      english: english,
                      balance: balance,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onAction(
    GemShopItem item, {
    required bool owned,
    required bool english,
    required int balance,
  }) async {
    final repo = ref.read(userRepositoryProvider);
    setState(() => _busy = true);
    try {
      if (!owned) {
        final ok = await showGemShopConfirmSheet(
          context: context,
          item: item,
          balance: balance,
          english: english,
        );
        if (!ok || !mounted) return;
      }
      // Purchase only unlocks; always activate so the home-screen icon updates.
      if (!owned) {
        await repo.purchaseGemShopSku(item.sku);
      }
      final profile = await repo.setAppIcon(item.sku);
      await hydrateLocalProfileFromServer(
        ref.read(sharedPreferencesProvider),
        profile,
      );
      ref.invalidate(userProfileProvider);
      await AppIconSwitcher.applySku(item.sku);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            english
                ? 'Using ${item.nameEn}'
                : 'ใช้ไอคอน ${item.nameTh} แล้ว',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : '$e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
