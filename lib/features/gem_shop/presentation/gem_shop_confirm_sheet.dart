import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../domain/gem_shop_catalog.dart';

Future<bool> showGemShopConfirmSheet({
  required BuildContext context,
  required GemShopItem item,
  required int balance,
  required bool english,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => _GemShopConfirmSheet(
      item: item,
      balance: balance,
      english: english,
    ),
  );
  return result == true;
}

class _GemShopConfirmSheet extends StatelessWidget {
  const _GemShopConfirmSheet({
    required this.item,
    required this.balance,
    required this.english,
  });

  final GemShopItem item;
  final int balance;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final enough = balance >= item.price;
    final after = enough ? balance - item.price : balance;
    final text = english ? AppTheme.latin : AppTheme.thai;

    return Container(
      // Same frame as the other confirm sheets (minigame play sheet).
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GemShopItemArt(item: item, size: 80),
          const SizedBox(height: AppSpacing.md),
          Text(
            item.name(english: english),
            textAlign: TextAlign.center,
            style: text(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF593E35),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item.description(english: english),
            textAlign: TextAlign.center,
            style: text(
              fontSize: 14,
              height: 1.45,
              color: const Color(0xFF75645C),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _BalanceLine(
            label: english ? 'Price' : 'ราคา',
            child: _GemPrice(price: item.price),
          ),
          _BalanceLine(
            label: enough
                ? (english ? 'Gems after purchase' : 'Gems หลังซื้อ')
                : (english ? 'Your gems' : 'Gems ที่มี'),
            child: Text(
              after.toString().replaceAllMapped(
                    RegExp(r'\B(?=(\d{3})+(?!\d))'),
                    (m) => ',',
                  ),
              style: AppTheme.latin(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF593E35),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: enough
                ? (english ? 'Confirm purchase' : 'ยืนยันการซื้อ')
                : (english ? 'Not enough gems' : 'Gems ไม่พอ'),
            enabled: enough,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
            child: Text(
              english ? 'Cancel' : 'ยกเลิก',
              style: text(
                fontSize: 15,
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

class _BalanceLine extends StatelessWidget {
  const _BalanceLine({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFECE4DA))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTheme.thai(
                fontSize: 14,
                color: const Color(0xFF593E35),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GemPrice extends StatelessWidget {
  const _GemPrice({required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    final formatted = price.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => ',',
        );
    return Row(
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
          '$formatted Gems',
          style: AppTheme.latin(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF15527D),
          ),
        ),
      ],
    );
  }
}

class GemShopItemArt extends StatelessWidget {
  const GemShopItemArt({super.key, required this.item, this.size = 73});

  final GemShopItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (item.avatar != null) {
      return CatalogAvatar(avatarId: item.avatar!.id, size: size);
    }
    final shield = item.kind == GemShopItemKind.streakShield;
    if (shield || item.kind == GemShopItemKind.streakRevival) {
      final fallback = shield ? Icons.shield_outlined : Icons.restore_rounded;
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: shield ? const Color(0xFFE7F4FF) : const Color(0xFFFFF0DF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Image.asset(
          item.assetPath!,
          width: size * 0.8,
          height: size * 0.8,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(fallback, size: size * 0.55),
        ),
      );
    }
    final path = item.assetPath;
    if (path != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size > 60 ? 22 : 12),
        child: Image.asset(
          path,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(Icons.image, size: size * 0.5),
        ),
      );
    }
    return SizedBox(width: size, height: size);
  }
}
