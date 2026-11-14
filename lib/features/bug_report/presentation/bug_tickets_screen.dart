import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../domain/bug_ticket.dart';

final myBugTicketsProvider =
    FutureProvider.autoDispose<List<BugTicketThread>>((ref) {
  return ref.watch(userRepositoryProvider).listMyBugTickets();
});

class BugTicketsScreen extends ConsumerWidget {
  const BugTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;
    final tickets = ref.watch(myBugTicketsProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.charcoal),
          onPressed: () => context.pop(),
        ),
        title: Text(
          ContentLocaleResolver.settingsBugReport(locale),
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: PrimaryButton(
          label: isEn ? 'Report a new problem' : 'แจ้งปัญหาใหม่',
          leading: const Icon(Icons.add_rounded, size: 20),
          onPressed: () async {
            await context.push('/settings/bug-report');
            ref.invalidate(myBugTicketsProvider);
          },
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myBugTicketsProvider.future),
        child: tickets.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ListView(
            children: [
              const SizedBox(height: 120),
              Center(
                child: Text(
                  isEn
                      ? 'Could not load your reports'
                      : 'โหลดไม่สำเร็จ ลองใหม่อีกครั้ง',
                  style: AppTheme.caption(english: isEn),
                ),
              ),
            ],
          ),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(
                    child: Text(
                      isEn ? 'No reports yet' : 'ยังไม่มีเรื่องที่แจ้ง',
                      style: AppTheme.caption(english: isEn),
                    ),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: items.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final t = items[i];
                final last = t.messages.isNotEmpty ? t.messages.last : null;
                final preview = last?.body ?? t.message;
                final done = t.ticket.status == BugTicketStatus.done;
                return Material(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      await context.push(
                        '/settings/bug-report/tickets/${t.ticket.id}',
                      );
                      ref.invalidate(myBugTicketsProvider);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                t.ticket.ticketCode,
                                style: textStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.charcoal,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _StatusChip(done: done, english: isEn),
                              const Spacer(),
                              if (last?.fromTeam == true)
                                Text(
                                  isEn ? 'Team replied' : 'ทีมงานตอบแล้ว',
                                  style: textStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.missionCompletedGreen,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(english: isEn),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.done, required this.english});

  final bool done;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.missionCompletedGreen : AppColors.mutedGray;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        done ? (english ? 'Fixed' : 'แก้แล้ว') : (english ? 'Open' : 'กำลังดู'),
        style: (english ? AppTheme.latin : AppTheme.thai)(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
