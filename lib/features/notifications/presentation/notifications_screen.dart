import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../weekly_report/domain/weekly_report.dart';
import '../../weekly_report/presentation/weekly_inbox_card.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final notificationsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.charcoal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.notificationsTitle(locale),
                      textAlign: TextAlign.center,
                      style: AppTheme.thai(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                      ),
                    ),
                  ),
                  notificationsAsync.maybeWhen(
                    data: (page) => page.unreadCount > 0
                        ? TextButton(
                            onPressed: () async {
                              await ref
                                  .read(notificationRepositoryProvider)
                                  .markAllRead();
                              ref.invalidate(notificationsProvider);
                              ref.invalidate(unreadNotificationCountProvider);
                            },
                            child: Text(
                              ContentLocaleResolver.notificationsMarkAllRead(
                                locale,
                              ),
                              style: AppTheme.thai(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentGreen,
                              ),
                            ),
                          )
                        : const SizedBox(width: 48),
                    orElse: () => const SizedBox(width: 48),
                  ),
                ],
              ),
            ),
            Expanded(
              child: notificationsAsync.when(
                data: (page) {
                  if (page.items.isEmpty) {
                    return _EmptyState(locale: locale);
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(notificationsProvider);
                      ref.invalidate(unreadNotificationCountProvider);
                      await ref.read(notificationsProvider.future);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      itemCount: page.items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = page.items[index];
                        if (item.type == 'weekly_report') {
                          return WeeklyInboxCard(
                            data: WeeklyInboxCardData.fromNotification(
                              item,
                              archive: _isArchive(item),
                            ),
                            locale: locale,
                            unread: item.isUnread,
                            timeLabel: ContentLocaleResolver
                                .notificationRelativeTime(item.sentAt, locale),
                            onTap: () => _onTap(context, ref, item),
                          );
                        }
                        return _NotificationTile(
                          item: item,
                          locale: locale,
                          onTap: () => _onTap(context, ref, item),
                        );
                      },
                    ),
                  );
                },
                loading: () => const Center(child: LoadingShimmer(height: 120)),
                error: (error, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      ContentLocaleResolver.notificationsLoadFailed(
                        error,
                        locale,
                      ),
                      textAlign: TextAlign.center,
                      style: AppTheme.thai(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification item,
  ) async {
    if (item.isUnread) {
      await ref.read(notificationRepositoryProvider).markRead(item.id);
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
    }

    final route = item.route;
    if (route != null && route.isNotEmpty && context.mounted) {
      if (item.type == 'weekly_report' && route.startsWith('/weekly-report/')) {
        final sep = route.contains('?') ? '&' : '?';
        context.go('$route${sep}source=inbox');
        return;
      }
      context.go(route);
      return;
    }
    if (context.mounted) context.pop();
  }
}

bool _isArchive(AppNotification item) {
  final now = DateTime.now();
  final monday = DateTime(now.year, now.month, now.day)
      .subtract(Duration(days: now.weekday - DateTime.monday));
  return item.sentAt.isBefore(monday);
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.locale,
    required this.onTap,
  });

  final AppNotification item;
  final ContentLocale locale;
  final VoidCallback onTap;

  IconData get _icon {
    return switch (item.type) {
      'first_banana' || 'banana_full' => Icons.eco_rounded,
      'daily_practice' => Icons.mic_none_rounded,
      'streak_reminder' => Icons.local_fire_department_rounded,
      'miss_you' => Icons.chat_bubble_outline_rounded,
      'event_start' ||
      'event_ending_soon' ||
      'event_ended' ||
      'event_reward' =>
        Icons.emoji_events_rounded,
      _ => Icons.notifications_none_rounded,
    };
  }

  Color get _iconColor {
    return switch (item.type) {
      'first_banana' || 'banana_full' => AppColors.accentGreen,
      'daily_practice' => AppColors.bananaYellow,
      'streak_reminder' => AppColors.streakOrange,
      'miss_you' => const Color(0xFF5B8DEF),
      'event_start' ||
      'event_ending_soon' ||
      'event_ended' ||
      'event_reward' =>
        const Color(0xFFE67E22),
      _ => AppColors.mutedGray,
    };
  }

  @override
  Widget build(BuildContext context) {
    final bodyStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_icon, color: _iconColor, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: bodyStyle(
                              fontSize: 15,
                              fontWeight: item.isUnread
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                              color: AppColors.charcoal,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (item.isUnread)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6, top: 4),
                            decoration: const BoxDecoration(
                              color: AppColors.accentGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: bodyStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedGray,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ContentLocaleResolver.notificationRelativeTime(
                        item.sentAt,
                        locale,
                      ),
                      style: AppTheme.latin(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final bodyStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 56,
              color: AppColors.mutedGray.withValues(alpha: 0.7),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              ContentLocaleResolver.notificationsEmptyTitle(locale),
              textAlign: TextAlign.center,
              style: bodyStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.landingBrown,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              ContentLocaleResolver.notificationsEmptyBody(locale),
              textAlign: TextAlign.center,
              style: bodyStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
