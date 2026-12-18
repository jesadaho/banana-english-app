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
import '../../../core/widgets/catalog_avatar.dart';
import '../../../core/widgets/pro_pill.dart';
import '../../journey/domain/perfect_minigame_stars.dart';
import '../../settings/domain/default_avatars.dart';
import '../domain/gem_shop_catalog.dart';
import 'gem_shop_confirm_sheet.dart';

class GemShopScreen extends ConsumerStatefulWidget {
  const GemShopScreen({super.key});

  @override
  ConsumerState<GemShopScreen> createState() => _GemShopScreenState();
}

class _GemShopScreenState extends ConsumerState<GemShopScreen> {
  GemShopFilter _filter = GemShopFilter.all;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final text = english ? AppTheme.latin : AppTheme.thai;
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final balance = profile?.bananaSeedBalance ??
        ref.watch(homeProfileProvider).bananaSeedBalance;
    final unlocked = ref.watch(unlockedAvatarIdsProvider);
    final shieldCount = profile?.streakShieldCount ?? 0;
    final revivalCount = profile?.streakRevivalCount ?? 0;
    final unlockedIcons = {
      GemShopCatalog.appIconClassic.sku,
      ...?profile?.unlockedAppIconIds,
    };
    final activeIcon =
        profile?.activeAppIconId ?? GemShopCatalog.appIconClassic.sku;
    final avatars = GemShopCatalog.shopAvatars();
    final availableAvatars = avatars.where((a) => !unlocked.contains(a.id));
    final displayedAvatars = _filter == GemShopFilter.all
        ? availableAvatars.take(2).toList()
        : [
            ...availableAvatars,
            ...avatars.where((a) => unlocked.contains(a.id))
          ];
    final textScaler = MediaQuery.textScalerOf(context);
    final avatarCardHeight = 125 + textScaler.scale(14) + textScaler.scale(12);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      'Gem Shop',
                      style: text(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF593E35),
                      ),
                    ),
                  ),
                  _GemBalanceChip(balance: balance),
                ],
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _TabChip(
                    label: english ? 'All' : 'ทั้งหมด',
                    selected: _filter == GemShopFilter.all,
                    onTap: () => setState(() => _filter = GemShopFilter.all),
                  ),
                  _TabChip(
                    label: 'Avatar',
                    selected: _filter == GemShopFilter.avatars,
                    onTap: () =>
                        setState(() => _filter = GemShopFilter.avatars),
                  ),
                  _TabChip(
                    label: 'Streak',
                    selected: _filter == GemShopFilter.streak,
                    onTap: () => setState(() => _filter = GemShopFilter.streak),
                  ),
                  _TabChip(
                    label: 'App Icon',
                    selected: _filter == GemShopFilter.icons,
                    onTap: () => setState(() => _filter = GemShopFilter.icons),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  if (_filter == GemShopFilter.avatars ||
                      (_filter == GemShopFilter.all &&
                          displayedAvatars.isNotEmpty)) ...[
                    _SectionHeading(
                      title: 'Avatar',
                      actionLabel: _filter == GemShopFilter.all
                          ? (english ? 'See all ›' : 'ดูทั้งหมด ›')
                          : null,
                      onAction: _filter == GemShopFilter.all
                          ? () => setState(
                                () => _filter = GemShopFilter.avatars,
                              )
                          : null,
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayedAvatars.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 9,
                        crossAxisSpacing: 9,
                        mainAxisExtent: avatarCardHeight,
                      ),
                      itemBuilder: (context, index) {
                        final avatar = displayedAvatars[index];
                        final owned = unlocked.contains(avatar.id);
                        return _AvatarCard(
                          avatar: avatar,
                          owned: owned,
                          english: english,
                          onTap: _busy
                              ? null
                              : () => _buy(
                                    GemShopCatalog.avatarItem(avatar)!,
                                    owned: owned,
                                  ),
                        );
                      },
                    ),
                    const SizedBox(height: 17),
                  ],
                  if (_filter == GemShopFilter.all ||
                      _filter == GemShopFilter.streak) ...[
                    _SectionHeading(
                      title: english ? 'Streak care' : 'ดูแลสตรีค',
                    ),
                    ...GemShopCatalog.streakItems.map((item) {
                      final count = item.kind == GemShopItemKind.streakShield
                          ? shieldCount
                          : revivalCount;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: _RowCard(
                          item: item,
                          english: english,
                          subtitleExtra: count > 0
                              ? (english
                                  ? ' · $count owned'
                                  : ' · มี $count สิทธิ์')
                              : '',
                          onTap: _busy ? null : () => _buy(item),
                        ),
                      );
                    }),
                    const SizedBox(height: 17),
                  ],
                  if (_filter == GemShopFilter.all ||
                      _filter == GemShopFilter.icons) ...[
                    _SectionHeading(
                      title: 'App Icon',
                      actionLabel: _filter == GemShopFilter.all
                          ? (english ? 'See all ›' : 'ดูทั้งหมด ›')
                          : null,
                      onAction: () => context.push('/gem-shop/app-icon'),
                    ),
                    if (_filter == GemShopFilter.all)
                      _RowCard(
                        item: GemShopCatalog.appIconClassic,
                        english: english,
                        titleOverride: english ? 'App icons' : 'ไอคอนแอป',
                        subtitleOverride: english
                            ? 'Change your home screen look'
                            : 'เปลี่ยนลุคบนหน้าจอหลัก',
                        trailingChevron: true,
                        onTap: () => context.push('/gem-shop/app-icon'),
                      )
                    else
                      ...GemShopCatalog.appIcons.map((item) {
                        final owned = unlockedIcons.contains(item.sku);
                        final active = activeIcon == item.sku ||
                            (item.sku == GemShopCatalog.appIconClassic.sku &&
                                (profile?.activeAppIconId == null ||
                                    profile!.activeAppIconId!.isEmpty));
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: _RowCard(
                            item: item,
                            english: english,
                            ownedLabel: owned
                                ? (active
                                    ? (english ? 'In use' : 'ใช้อยู่')
                                    : (english ? 'Owned' : 'มีแล้ว'))
                                : null,
                            onTap: () => context.push(
                              Uri(
                                path: '/gem-shop/app-icon',
                                queryParameters: {'icon': item.sku},
                              ).toString(),
                            ),
                          ),
                        );
                      }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _buy(GemShopItem item, {bool owned = false}) async {
    if (owned) {
      if (item.kind == GemShopItemKind.avatar && item.avatar != null) {
        await _selectAvatar(item.avatar!.id);
      }
      return;
    }
    final locale = ref.read(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final balance =
        ref.read(userProfileProvider).valueOrNull?.bananaSeedBalance ??
            ref.read(homeProfileProvider).bananaSeedBalance;
    final ok = await showGemShopConfirmSheet(
      context: context,
      item: item,
      balance: balance,
      english: english,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(userRepositoryProvider);
      var profile = item.kind == GemShopItemKind.avatar
          ? await repo.unlockAvatar(
              item.sku,
              perfectMinigameStars: ref.read(perfectMinigameStarsProvider),
            )
          : await repo.purchaseGemShopSku(item.sku);
      // App-icon purchase only unlocks — activate so the OS icon updates.
      if (item.kind == GemShopItemKind.appIcon) {
        profile = await repo.setAppIcon(item.sku);
      }
      await hydrateLocalProfileFromServer(
        ref.read(sharedPreferencesProvider),
        profile,
      );
      ref.invalidate(userProfileProvider);
      if (item.kind == GemShopItemKind.appIcon) {
        await AppIconSwitcher.applySku(item.sku);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            english ? 'Purchased ${item.nameEn}' : 'ซื้อ ${item.nameTh} แล้ว',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException
          ? e.message
          : (english ? 'Purchase failed' : 'ซื้อไม่สำเร็จ');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectAvatar(String id) async {
    try {
      await ref.read(avatarIdProvider.notifier).setAvatarId(id);
      final profile = await ref.read(userRepositoryProvider).selectAvatar(id);
      await hydrateLocalProfileFromServer(
        ref.read(sharedPreferencesProvider),
        profile,
      );
      ref.invalidate(userProfileProvider);
    } catch (_) {}
  }
}

class _GemBalanceChip extends StatelessWidget {
  const _GemBalanceChip({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    final formatted = balance.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => ',',
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F8FD),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFDEEDF8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/home/gem_icon.webp',
            width: 17,
            height: 17,
            errorBuilder: (_, __, ___) => const Text('💎'),
          ),
          const SizedBox(width: 4),
          Text(
            formatted,
            style: AppTheme.latin(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF15527D),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Centred in the 40px row; text centred inside so Thai and Latin labels
    // sit on the same line.
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Center(
        child: Material(
        color: selected ? const Color(0xFFFFF0AE) : Colors.white,
        borderRadius: BorderRadius.circular(40),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(40),
          child: Container(
            height: 34,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: selected
                    ? const Color(0xFFF5DF86)
                    : const Color(0xFFECE4DA),
              ),
            ),
            child: Text(
              label,
              style: AppTheme.thai(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF593E35),
                height: 1.2,
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTheme.thai(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF593E35),
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: AppTheme.thai(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF593E35),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvatarCard extends StatelessWidget {
  const _AvatarCard({
    required this.avatar,
    required this.owned,
    required this.english,
    required this.onTap,
  });

  final DefaultAvatar avatar;
  final bool owned;
  final bool english;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(5, 10, 5, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECE4DA)),
          ),
          child: Column(
            children: [
              CatalogAvatar(avatarId: avatar.id, size: 73),
              const SizedBox(height: 5),
              Text(
                avatar.nameFor(english: english),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (english ? AppTheme.latin : AppTheme.thai)(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF593E35),
                ),
              ),
              const SizedBox(height: 4),
              owned
                  ? _OwnedPill(label: english ? 'Owned' : 'มีแล้ว')
                  : _PricePill(price: avatar.seedCost),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.item,
    required this.english,
    this.onTap,
    this.subtitleExtra = '',
    this.titleOverride,
    this.subtitleOverride,
    this.ownedLabel,
    this.trailingChevron = false,
  });

  final GemShopItem item;
  final bool english;
  final VoidCallback? onTap;
  final String subtitleExtra;
  final String? titleOverride;
  final String? subtitleOverride;
  final String? ownedLabel;
  final bool trailingChevron;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECE4DA)),
          ),
          child: Row(
            children: [
              GemShopItemArt(item: item, size: 46),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            titleOverride ?? item.name(english: english),
                            style: (english ? AppTheme.latin : AppTheme.thai)(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF593E35),
                            ),
                          ),
                        ),
                        if (item.proOnly) ...[
                          const SizedBox(width: 6),
                          ProPill(
                            compact: true,
                            semanticsLabel:
                                '${item.name(english: english)} · Pro',
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      (subtitleOverride ?? item.description(english: english)) +
                          subtitleExtra,
                      style: (english ? AppTheme.latin : AppTheme.thai)(
                        fontSize: 12,
                        height: 1.45,
                        color: const Color(0xFF75645C),
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingChevron)
                const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFF75645C))
              else if (ownedLabel != null)
                _OwnedPill(label: ownedLabel!)
              else
                _PricePill(price: item.price),
            ],
          ),
        ),
      ),
    );
  }
}

class _PricePill extends StatelessWidget {
  const _PricePill({required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    final formatted = price.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => ',',
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      constraints: const BoxConstraints(minHeight: 24),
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
            errorBuilder: (_, __, ___) =>
                const Text('💎', style: TextStyle(fontSize: 12)),
          ),
          const SizedBox(width: 3),
          Text(
            formatted,
            style: AppTheme.latin(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF15527D),
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnedPill extends StatelessWidget {
  const _OwnedPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      constraints: const BoxConstraints(minHeight: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF6FF),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        label,
        style: AppTheme.thai(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF15527D),
        ),
      ),
    );
  }
}
