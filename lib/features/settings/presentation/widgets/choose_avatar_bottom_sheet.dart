import '../../../../core/widgets/catalog_avatar.dart';
import '../../../subscription/subscription_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../events/data/events_repository.dart';
import '../../../journey/domain/perfect_minigame_stars.dart';
import '../../../journey/presentation/widgets/perfect_stars_card.dart';
import '../../domain/default_avatars.dart';

Future<void> showChooseAvatarBottomSheet(BuildContext context) {
  final sheetContext = rootNavigatorKey.currentContext ?? context;
  return showModalBottomSheet<void>(
    context: sheetContext,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => const ChooseAvatarBottomSheet(),
  );
}

class ChooseAvatarBottomSheet extends ConsumerStatefulWidget {
  const ChooseAvatarBottomSheet({super.key});

  @override
  ConsumerState<ChooseAvatarBottomSheet> createState() =>
      _ChooseAvatarBottomSheetState();
}

class _ChooseAvatarBottomSheetState
    extends ConsumerState<ChooseAvatarBottomSheet> {
  bool _unlocking = false;

  Future<void> _onTapAvatar(DefaultAvatar avatar) async {
    if (_unlocking) return;

    final locale = ref.read(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final unlocked = ref.read(unlockedAvatarIdsProvider);
    final tier = ref.read(effectiveSubscriptionProvider).tier;
    if (!avatar.availableFor(tier)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(english
              ? 'This avatar requires ${avatar.rarity == AvatarRarity.proMax ? "Pro Max" : "Pro"}.'
              : 'ตัวนี้สำหรับสมาชิก ${avatar.rarity == AvatarRarity.proMax ? "Pro Max" : "Pro"}')));
      return;
    }
    final isUnlocked =
        avatar.membersOnly || unlocked.contains(avatar.id) || avatar.isFree;
    final name = avatar.nameFor(english: english);

    if (isUnlocked) {
      // Optimistic: show the yellow ring now, save in the background, and
      // roll back only if the API fails.
      final previousId = ref.read(avatarIdProvider);
      if (previousId == avatar.id) return;
      await ref.read(avatarIdProvider.notifier).setAvatarId(avatar.id);
      try {
        await ref.read(userRepositoryProvider).selectAvatar(avatar.id);
      } catch (_) {
        // Roll back unless the learner already picked another one.
        if (ref.read(avatarIdProvider) == avatar.id) {
          await ref.read(avatarIdProvider.notifier).setAvatarId(previousId);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(english
                  ? 'Could not save avatar. Please try again.'
                  : 'บันทึกไม่สำเร็จ กรุณาลองอีกครั้ง')));
        }
      }
      return;
    }

    final perfectStars = ref.read(perfectMinigameStarsProvider);
    if (avatar.minPerfectStars > 0 && perfectStars < avatar.minPerfectStars) {
      if (!mounted) return;
      final neededMore = avatar.minPerfectStars - perfectStars;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              ContentLocaleResolver.settingsNotEnoughPerfectStars(locale),
              style: textStyle(fontWeight: FontWeight.w700),
            ),
            content: Text(
              ContentLocaleResolver.settingsNotEnoughPerfectStarsBody(
                neededMore,
                name,
                locale,
              ),
              style: textStyle(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(
                  ContentLocaleResolver.settingsOk(locale),
                  style: textStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      );
      return;
    }

    final seeds = ref.read(homeProfileProvider).bananaSeedBalance;
    if (seeds < avatar.seedCost) {
      if (!mounted) return;
      final neededMore = avatar.seedCost - seeds;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              ContentLocaleResolver.settingsNotEnoughSeeds(locale),
              style: textStyle(fontWeight: FontWeight.w700),
            ),
            content: Text(
              ContentLocaleResolver.settingsNotEnoughSeedsBody(
                neededMore,
                name,
                locale,
              ),
              style: textStyle(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(
                  ContentLocaleResolver.settingsOk(locale),
                  style: textStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            ContentLocaleResolver.settingsUnlockAvatarTitle(name, locale),
            style: textStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            avatar.minPerfectStars > 0
                ? ContentLocaleResolver
                    .settingsUnlockAvatarBodyWithPerfectStars(
                    avatar.seedCost,
                    avatar.minPerfectStars,
                    locale,
                  )
                : ContentLocaleResolver.settingsUnlockAvatarBody(
                    avatar.seedCost,
                    locale,
                  ),
            style: textStyle(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                ContentLocaleResolver.settingsCancel(locale),
                style: textStyle(),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                ContentLocaleResolver.settingsUnlock(locale),
                style: textStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _unlocking = true);
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      if (avatar.minPerfectStars > 0) {
        await ref.read(serverPerfectStarsProvider.notifier).syncNow();
      }
      final profile = await ref.read(userRepositoryProvider).unlockAvatar(
            avatar.id,
            perfectMinigameStars: perfectStars,
          );
      await hydrateLocalProfileFromServer(prefs, profile);
      await ref.read(avatarIdProvider.notifier).setAvatarId(avatar.id);
      ref.invalidate(userProfileProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsUnlockSuccess(name, locale),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      if (error.toString().contains('Perfect Stars')) {
        final currentPerfect = ref.read(perfectMinigameStarsProvider);
        final neededMore = (avatar.minPerfectStars - currentPerfect)
            .clamp(1, avatar.minPerfectStars);
        await showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: Text(
                ContentLocaleResolver.settingsNotEnoughPerfectStars(locale),
                style: textStyle(fontWeight: FontWeight.w700),
              ),
              content: Text(
                ContentLocaleResolver.settingsNotEnoughPerfectStarsBody(
                  neededMore,
                  name,
                  locale,
                ),
                style: textStyle(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    ContentLocaleResolver.settingsOk(locale),
                    style: textStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            );
          },
        );
        return;
      }
      if (error.toString().contains('Insufficient')) {
        final currentSeeds = ref.read(homeProfileProvider).bananaSeedBalance;
        final neededMore =
            (avatar.seedCost - currentSeeds).clamp(1, avatar.seedCost);
        await showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: Text(
                ContentLocaleResolver.settingsNotEnoughSeeds(locale),
                style: textStyle(fontWeight: FontWeight.w700),
              ),
              content: Text(
                ContentLocaleResolver.settingsNotEnoughSeedsBody(
                  neededMore,
                  name,
                  locale,
                ),
                style: textStyle(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    ContentLocaleResolver.settingsOk(locale),
                    style: textStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            );
          },
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsUnlockFailed(error, locale),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _unlocking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedId = ref.watch(avatarIdProvider);
    final unlocked = ref.watch(unlockedAvatarIdsProvider);
    final seeds = ref.watch(homeProfileProvider).bananaSeedBalance;
    final perfectStars = ref.watch(perfectMinigameStarsProvider);
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // "14/23" — owned out of what the picker shows (hidden ones excluded).
    final memberTier = ref.watch(effectiveSubscriptionProvider).tier;
    final shown = DefaultAvatars.all
        .where((a) => DefaultAvatars.isShownInPicker(a, unlocked))
        .toList();
    final owned = shown
        .where((a) => a.membersOnly
            ? a.availableFor(memberTier)
            : a.isFree || unlocked.contains(a.id))
        .length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _SeedChip(seeds: seeds),
              const Spacer(),
              Text.rich(
                TextSpan(
                  text: ContentLocaleResolver.settingsChooseAvatar(locale),
                  children: [
                    TextSpan(
                      text: '  $owned/${shown.length}',
                      style: AppTheme.latin(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                ),
                style: (english ? AppTheme.latin : AppTheme.thai)(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.mutedGray,
                  ),
                ),
              ),
            ],
          ),
          if (_unlocking) ...[
            const SizedBox(height: AppSpacing.sm),
            const LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _EventAvatarSection(
                    english: english,
                    selectedId: selectedId,
                    onTap: _onTapAvatar,
                  ),
                  _RaritySection(
                    rarity: AvatarRarity.common,
                    title: 'STARTER',
                    subtitle:
                        ContentLocaleResolver.settingsRarityStarterSub(locale),
                    badgeColor: const Color(0xFF5CB87A),
                    badgeBg: const Color(0xFFE8F5E9),
                    english: english,
                    selectedId: selectedId,
                    unlocked: unlocked,
                    perfectStars: perfectStars,
                    onTap: _onTapAvatar,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _RaritySection(
                    rarity: AvatarRarity.rare,
                    title: 'RARE',
                    subtitle:
                        ContentLocaleResolver.settingsRarityRareSub(locale),
                    badgeColor: const Color(0xFF5B9BD5),
                    badgeBg: const Color(0xFFEAF4FF),
                    english: english,
                    selectedId: selectedId,
                    unlocked: unlocked,
                    perfectStars: perfectStars,
                    onTap: _onTapAvatar,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _RaritySection(
                    rarity: AvatarRarity.legendary,
                    title: 'LEGENDARY',
                    subtitle: ContentLocaleResolver.settingsRarityLegendarySub(
                      locale,
                    ),
                    badgeColor: const Color(0xFFE6B84D),
                    badgeBg: const Color(0xFFFFF3C4),
                    english: english,
                    selectedId: selectedId,
                    unlocked: unlocked,
                    perfectStars: perfectStars,
                    onTap: _onTapAvatar,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _RaritySection(
                      rarity: AvatarRarity.pro,
                      title: 'PRO',
                      subtitle: english
                          ? 'Membership avatars'
                          : 'อวาตาร์สำหรับสมาชิก',
                      badgeColor: const Color(0xFF9B782B),
                      badgeBg: const Color(0xFFFFF3CF),
                      english: english,
                      selectedId: selectedId,
                      unlocked: unlocked,
                      perfectStars: perfectStars,
                      onTap: _onTapAvatar),
                  const SizedBox(height: AppSpacing.lg),
                  _RaritySection(
                      rarity: AvatarRarity.proMax,
                      title: 'PRO MAX',
                      subtitle: english
                          ? 'Membership avatars'
                          : 'อวาตาร์สำหรับสมาชิก',
                      badgeColor: const Color(0xFF9B782B),
                      badgeBg: const Color(0xFFFFF3CF),
                      english: english,
                      selectedId: selectedId,
                      unlocked: unlocked,
                      perfectStars: perfectStars,
                      onTap: _onTapAvatar),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeedChip extends StatelessWidget {
  const _SeedChip({required this.seeds});

  final int seeds;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/home/gem_icon.webp',
            width: 18,
            height: 18,
            errorBuilder: (_, __, ___) => Text('💎', style: AppTheme.emoji(14)),
          ),
          const SizedBox(width: 4),
          Text(
            '$seeds',
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventAvatarSection extends ConsumerWidget {
  const _EventAvatarSection({
    required this.english,
    required this.selectedId,
    required this.onTap,
  });

  final bool english;
  final String selectedId;
  final ValueChanged<DefaultAvatar> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventAvatarsProvider).values.toList();
    if (events.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'EVENT',
                  style: AppTheme.latin(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFE67E22),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  english
                      ? 'Unlocked from events'
                      : 'ปลดล็อกจากอีเวนต์',
                  style: AppTheme.thai(
                    fontSize: 12,
                    color: AppColors.mutedGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: events.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              childAspectRatio: 0.84,
            ),
            itemBuilder: (context, index) {
              final event = events[index];
              final avatar = DefaultAvatar(
                id: event.id,
                assetPath: DefaultAvatars.fallbackAsset,
                rarity: AvatarRarity.common,
                seedCost: 0,
                nameTh: event.nameTh,
                nameEn: event.nameEn,
                taglineTh: english ? 'Event reward' : 'รางวัลอีเวนต์',
                taglineEn: 'Event reward',
              );
              return _AvatarGridTile(
                avatar: avatar,
                english: english,
                selected: avatar.id == selectedId,
                unlocked: true,
                perfectStars: 0,
                onTap: () => onTap(avatar),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RaritySection extends ConsumerWidget {
  const _RaritySection({
    required this.rarity,
    required this.title,
    required this.subtitle,
    required this.badgeColor,
    required this.badgeBg,
    required this.english,
    required this.selectedId,
    required this.unlocked,
    required this.perfectStars,
    required this.onTap,
  });

  final AvatarRarity rarity;
  final String title;
  final String subtitle;
  final Color badgeColor;
  final Color badgeBg;
  final bool english;
  final String selectedId;
  final Set<String> unlocked;
  final int perfectStars;
  final ValueChanged<DefaultAvatar> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tier = ref.watch(effectiveSubscriptionProvider).tier;
    final avatars = DefaultAvatars.byRarity(rarity, purchasedIds: unlocked);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                title,
                style: AppTheme.latin(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: badgeColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                subtitle,
                style: AppTheme.thai(
                  fontSize: 12,
                  color: AppColors.mutedGray,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: avatars.length,
          // 3 columns, no names — the picture is the choice.
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: 0.84,
          ),
          itemBuilder: (context, index) {
            final avatar = avatars[index];
            final isUnlocked = avatar.membersOnly
                ? avatar.availableFor(tier)
                : unlocked.contains(avatar.id) || avatar.isFree;
            return _AvatarGridTile(
              avatar: avatar,
              english: english,
              selected: avatar.id == selectedId,
              unlocked: isUnlocked,
              perfectStars: perfectStars,
              onTap: () => onTap(avatar),
            );
          },
        ),
      ],
    );
  }
}

class _AvatarGridTile extends StatelessWidget {
  const _AvatarGridTile({
    required this.avatar,
    required this.english,
    required this.selected,
    required this.unlocked,
    required this.perfectStars,
    required this.onTap,
  });

  final DefaultAvatar avatar;
  final bool english;
  final bool selected;
  final bool unlocked;
  final int perfectStars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // No visible name (3-col grid); keep it for screen readers.
    return Semantics(
      button: true,
      selected: selected,
      label: avatar.nameFor(english: english),
      // Whole tile taps; the ripple sits on the avatar circle only, so it
      // centers where the finger is (not on the tile + price row).
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(builder: (context, constraints) {
                  final size = constraints.biggest.shortestSide;
                  return Center(
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: Opacity(
                              opacity: unlocked ? 1 : 0.45,
                              child: CatalogAvatar(
                                avatarId: avatar.id,
                                size: size,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Material(
                              type: MaterialType.transparency,
                              shape: const CircleBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: _tap,
                                customBorder: const CircleBorder(),
                              ),
                            ),
                          ),
                          if (selected)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.bananaYellow,
                                      width: 3.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (selected)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppColors.bananaYellow,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: AppColors.charcoal,
                                ),
                              ),
                            ),
                          if (!unlocked)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppColors.charcoal
                                      .withValues(alpha: 0.7),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.lock_rounded,
                                  size: 12,
                                  color: AppColors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              // Cost only while locked; same height everywhere keeps rows even.
              SizedBox(
                height: 24,
                child: unlocked
                    ? null
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (avatar.minPerfectStars > 0) ...[
                            _PerfectStarsCostPill(
                              required: avatar.minPerfectStars,
                              met: perfectStars >= avatar.minPerfectStars,
                            ),
                            const SizedBox(width: 4),
                          ],
                          if (avatar.membersOnly)
                            Text(
                              avatar.rarity == AvatarRarity.proMax
                                  ? 'Pro Max'
                                  : 'Pro',
                              style: AppTheme.latin(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.charcoal,
                              ),
                            )
                          else
                            _SeedCostPill(cost: avatar.seedCost),
                        ],
                      ),
                      ),
              ),
            ],
          ),
      ),
    );
  }

  void _tap() {
    AppHaptics.selection();
    onTap();
  }
}

class _PerfectStarsCostPill extends StatelessWidget {
  const _PerfectStarsCostPill({
    required this.required,
    required this.met,
  });

  final int required;
  final bool met;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: met ? const Color(0xFFFFF8E1) : AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: met ? AppColors.bananaYellow : AppColors.cardBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            PerfectStarsBadge.assetPath,
            width: 14,
            height: 14,
            errorBuilder: (_, __, ___) => Text('⭐', style: AppTheme.emoji(12)),
          ),
          const SizedBox(width: 4),
          Text(
            '$required',
            style: AppTheme.latin(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: met ? AppColors.landingBrown : AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeedCostPill extends StatelessWidget {
  const _SeedCostPill({required this.cost});

  final int cost;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/home/gem_icon.webp',
            width: 14,
            height: 14,
            errorBuilder: (_, __, ___) => Text('💎', style: AppTheme.emoji(12)),
          ),
          const SizedBox(width: 4),
          Text(
            '$cost',
            style: AppTheme.latin(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
