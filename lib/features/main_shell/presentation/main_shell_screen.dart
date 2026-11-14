import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../clips/clips_access.dart';
import '../../clips/clips_debug.dart';
import '../../clips/data/clips_repository.dart';
import '../../live_talk/data/live_talk_repository.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../learn/presentation/widgets/foundation_map/path_tutorial.dart';
import '../../learn/presentation/widgets/foundation_map/path_tutorial_overlay.dart';

/// Height of the tab row, not including the home-indicator inset.
abstract final class AppBottomNav {
  static const contentHeight = 64.0;

  /// Extra bottom space so a modal sheet sits above the tab bar.
  ///
  /// Nested tab overlays already end above the bar — don't add a second gap.
  /// Only lift when the overlay actually covers the tab bar.
  static double sheetGap(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final overlay = Overlay.maybeOf(context);
    final box = overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return keyboard;
    final window = View.of(context);
    final windowHeight = window.physicalSize.height / window.devicePixelRatio;
    final overlayBottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    final coversNav = overlayBottom >= windowHeight - 8;
    if (!coversNav) return keyboard;
    return keyboard + contentHeight + media.padding.bottom;
  }
}

class MainShellScreen extends ConsumerWidget {
  const MainShellScreen({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onTap(BuildContext context, WidgetRef ref, int index) {
    if (index != navigationShell.currentIndex) {
      AppHaptics.selection();
    }
    // Conversation is branch index 1: fresh Live Talk rooms on every visit.
    if (index == 1) {
      ref.invalidate(liveTalkRoomsProvider);
    }
    // Clips is branch index 5 (replaces the Settings tab when enabled).
    if (index == 5) {
      ref.invalidate(clipsHomeProvider);
    }
    // Growth is branch index 3: Journey, Conversation, Games, Growth, Settings.
    if (index == 3) {
      ref.read(journeyBadgeProvider.notifier).state = false;
      // Refresh activity when opening Growth (e.g. after finishing a mission).
      // Do not invalidate series here — a failed reload blanked the whole screen.
      ref.invalidate(recentActivityProvider);
      ref.invalidate(activityListProvider);
      ref.invalidate(activityDaysProvider);
      ref.invalidate(latestActivityBySimulationProvider);
    }

    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journeyHasBadge = ref.watch(journeyBadgeProvider);
    final locale = ref.watch(contentLocaleProvider);
    final tabIndex = navigationShell.currentIndex;
    // Branch order: Train, Conversation, Games, Growth, Settings.
    final showPathTutorial =
        tabIndex == 0 && ref.watch(pathTutorialShouldShowProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        Scaffold(
          backgroundColor: AppColors.creamBackground,
          body: navigationShell,
          bottomNavigationBar: _AppBottomNavBar(
            currentIndex: navigationShell.currentIndex,
            journeyHasBadge: journeyHasBadge,
            locale: locale,
            showClips: clipsVisible(
              ref.watch(featureFlagsProvider).valueOrNull,
              environment: ref.watch(apiEnvironmentProvider),
            ),
            onTap: (index) => _onTap(context, ref, index),
            // Videos tab in the test black theme: black bar on that tab only.
            dark: navigationShell.currentIndex == 5 &&
                ref.watch(clipsDarkThemeProvider),
          ),
        ),
        if (showPathTutorial)
          PathTutorialOverlay(
            onFinished: ({required bool completed}) {
              ref.read(pathTutorialShouldShowProvider.notifier).state = false;
              if (completed) {
                ref.read(pathTutorialMapApiProvider)?.openTutorialFirstLesson();
              }
            },
          ),
      ],
    );
  }
}

class _AppBottomNavBar extends StatelessWidget {
  const _AppBottomNavBar({
    required this.currentIndex,
    required this.onTap,
    required this.journeyHasBadge,
    required this.locale,
    this.showClips = false,
    this.dark = false,
  });

  /// Learn · Conversation · Games · Videos · Me (Settings moves into Me).
  final bool showClips;

  /// Black bar (Videos tab, test black theme).
  final bool dark;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool journeyHasBadge;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF101010) : AppColors.creamBackground,
        border: dark
            ? const Border(top: BorderSide(color: Color(0xFF333333)))
            : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            6,
            AppSpacing.md,
            6,
          ),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.route_rounded,
                label: ContentLocaleResolver.navLearn(locale),
                selected: currentIndex == 0,
                dark: dark,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.forum_rounded,
                label: ContentLocaleResolver.navConversation(locale),
                selected: currentIndex == 1,
                dark: dark,
                onTap: () => onTap(1),
              ),
              _NavItem(
                icon: Icons.sports_esports_rounded,
                label: ContentLocaleResolver.navGames(locale),
                selected: currentIndex == 2,
                dark: dark,
                onTap: () => onTap(2),
              ),
              if (showClips)
                _NavItem(
                  icon: Icons.smart_display_rounded,
                  label: ContentLocaleResolver.isEnglish(locale) ? 'Videos' : 'วิดีโอ',
                  selected: currentIndex == 5,
                  dark: dark,
                  onTap: () => onTap(5),
                ),
              _NavItem(
                icon: Icons.eco_rounded,
                // Growth is now "Me": the learner's own character as the icon.
                label: ContentLocaleResolver.isEnglish(locale) ? 'Me' : 'ฉัน',
                avatar: true,
                // Settings lives under Me when the Clips tab is on.
                selected: currentIndex == 3 || (showClips && currentIndex == 4),
                dark: dark,
                showBadge: journeyHasBadge,
                onTap: () => onTap(3),
              ),
              if (!showClips)
                _NavItem(
                  icon: Icons.settings_rounded,
                  label: ContentLocaleResolver.navSettings(locale),
                  selected: currentIndex == 4,
                  onTap: () => onTap(4),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    this.icon,
    this.assetPath,
    required this.label,
    required this.selected,
    required this.onTap,
    this.showBadge = false,
    this.avatar = false,
    this.dark = false,
  }) : assert(icon != null || assetPath != null);

  final bool dark;

  final IconData? icon;
  final String? assetPath;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showBadge;

  /// Show the learner's avatar (yellow ring when selected) instead of [icon].
  final bool avatar;

  @override
  Widget build(BuildContext context) {
    final color = dark
        ? (selected ? const Color(0xFFF5D84D) : const Color(0xFF999999))
        : selected
            ? AppColors.landingBrown
            : AppColors.landingBrown.withValues(alpha: 0.42);

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: avatar
                          ? Center(
                              child: Container(
                                width: 28,
                                height: 28,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: selected
                                      ? AppColors.bananaYellow
                                      : Colors.transparent,
                                ),
                                child: Opacity(
                                  opacity: selected ? 1 : 0.7,
                                  child: const UserAvatar(
                                    size: 24,
                                    borderWidth: 0,
                                    showShadow: false,
                                  ),
                                ),
                              ),
                            )
                          : assetPath != null
                          ? Center(
                              child: ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  color,
                                  BlendMode.srcIn,
                                ),
                                child: Image.asset(
                                  assetPath!,
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Icon(
                                    icon ?? Icons.help_outline_rounded,
                                    size: 20,
                                    color: color,
                                  ),
                                ),
                              ),
                            )
                          : Icon(icon!, size: 20, color: color),
                    ),
                    if (showBadge)
                      Positioned(
                        top: 1,
                        right: 1,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.listeningRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.thai(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
