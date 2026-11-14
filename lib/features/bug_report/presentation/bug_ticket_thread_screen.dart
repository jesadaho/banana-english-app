import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/user_error_feedback.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/bug_ticket.dart';

final bugTicketProvider =
    FutureProvider.autoDispose.family<BugTicketThread, String>((ref, id) {
  return ref.watch(userRepositoryProvider).getBugTicket(id);
});

class BugTicketThreadScreen extends ConsumerStatefulWidget {
  const BugTicketThreadScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  ConsumerState<BugTicketThreadScreen> createState() =>
      _BugTicketThreadScreenState();
}

class _BugTicketThreadScreenState extends ConsumerState<BugTicketThreadScreen> {
  final _controller = TextEditingController();
  BugTicketThread? _sent;
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final thread = await ref
          .read(userRepositoryProvider)
          .replyBugTicket(widget.ticketId, body);
      if (!mounted) return;
      _controller.clear();
      setState(() => _sent = thread);
    } catch (error) {
      if (!mounted) return;
      final isEn =
          ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
      showUserErrorSnackBar(
        context,
        source: 'bug_report',
        message: error is ApiException
            ? error.message
            : (isEn ? 'Could not send' : 'ส่งไม่สำเร็จ ลองใหม่อีกครั้ง'),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn =
        ContentLocaleResolver.isEnglish(ref.watch(contentLocaleProvider));
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;
    final async = ref.watch(bugTicketProvider(widget.ticketId));
    final thread = _sent ?? async.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.charcoal),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go('/settings/bug-report/tickets'),
        ),
        title: Text(
          thread?.ticket.ticketCode ?? (isEn ? 'Report' : 'เรื่องที่แจ้ง'),
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: thread == null
                  ? Center(
                      child: async.hasError
                          ? Text(
                              isEn
                                  ? 'Could not load this report'
                                  : 'โหลดไม่สำเร็จ ลองใหม่อีกครั้ง',
                              style: AppTheme.caption(english: isEn),
                            )
                          : const CircularProgressIndicator(),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        _sent = null;
                        ref.invalidate(bugTicketProvider(widget.ticketId));
                        await ref.read(
                          bugTicketProvider(widget.ticketId).future,
                        );
                      },
                      child: ListView(
                        reverse: true,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          for (final m in thread.messages.reversed)
                            _Bubble(
                              text: m.body,
                              fromTeam: m.fromTeam,
                              english: isEn,
                            ),
                          _Bubble(
                            text: thread.message,
                            fromTeam: false,
                            english: isEn,
                          ),
                        ],
                      ),
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              color: AppColors.white,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !_sending,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      onChanged: (_) => setState(() {}),
                      style: AppTheme.body(english: isEn),
                      decoration: InputDecoration(
                        hintText: isEn ? 'Write a reply…' : 'พิมพ์ตอบกลับ…',
                        hintStyle: AppTheme.caption(english: isEn),
                        counterText: '',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _controller.text.trim().isEmpty || _sending
                        ? null
                        : () => unawaited(_send()),
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: AppColors.charcoal,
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
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.fromTeam,
    required this.english,
  });

  final String text;
  final bool fromTeam;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Align(
      alignment: fromTeam ? Alignment.centerLeft : Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: fromTeam ? AppColors.white : AppColors.levelCardYellow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (fromTeam)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    english ? 'Banana English team' : 'ทีมงาน Banana English',
                    style: textStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.missionCompletedGreen,
                    ),
                  ),
                ),
              Text(text, style: AppTheme.body(english: english)),
            ],
          ),
        ),
      ),
    );
  }
}
