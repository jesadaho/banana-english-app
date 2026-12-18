import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pro_pill.dart';
import '../../subscription/subscription_access.dart';
import '../data/live_talk_repository.dart';
import '../domain/live_talk_room.dart';
import '../live_talk_access.dart';
import '../live_talk_routes.dart';
import 'live_talk_speak_pro.dart';

Future<void> showLiveTalkJoinSheet(
  BuildContext context, {
  required LiveTalkRoom room,
}) {
  // Root navigator: the sheet and its dim cover the tab bar, same as the
  // Create Live sheet and other app popups.
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    builder: (_) => LiveTalkJoinSheet(room: room),
  );
}

class LiveTalkJoinSheet extends ConsumerStatefulWidget {
  const LiveTalkJoinSheet({super.key, required this.room});

  final LiveTalkRoom room;

  @override
  ConsumerState<LiveTalkJoinSheet> createState() => _LiveTalkJoinSheetState();
}

class _LiveTalkJoinSheetState extends ConsumerState<LiveTalkJoinSheet> {
  bool _joining = false;

  String _joinError(Object error, ContentLocale locale) {
    String? message;
    if (error is ApiException) {
      message = error.message;
    } else if (error is DioException) {
      final nested = error.error;
      if (nested is ApiException) message = nested.message;
      final data = error.response?.data;
      if (message == null && data is Map) {
        message = data['message']?.toString();
      }
    }
    if (message == 'kicked') {
      return ContentLocaleResolver.liveTalkJoinKicked(locale);
    }
    if (message == 'listener_full') {
      return ContentLocaleResolver.liveTalkJoinListenerFull(locale);
    }
    return ContentLocaleResolver.isEnglish(locale)
        ? "Couldn't join. Try again."
        : 'เข้าห้องไม่ได้ ลองอีกครั้ง';
  }

  Future<void> _join(String role) async {
    if (_joining) return;
    setState(() => _joining = true);
    try {
      final result = await ref.read(liveTalkRepositoryProvider).joinRoom(
            roomId: widget.room.id,
            role: role,
          );
      if (result.officialSpeakTrialUsed) noteOfficialSpeakTrialUsed(ref);
      if (!mounted) return;
      // Grab the router before closing: the sheet's context goes away.
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.push(
        LiveTalkRoutes.room(result.room.id),
        extra: LiveTalkRoomArgs(
          roomId: result.room.id,
          role: result.role,
          livekitUrl: result.livekitUrl,
          token: result.token,
          title: result.room.title,
          initialRoom: result.room,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _joining = false);
      final locale = ref.read(contentLocaleProvider);
      if (liveTalkApiCode(error) == 'speak_pro_required') {
        noteOfficialSpeakTrialUsed(ref);
        await showLiveTalkSpeakProSheet(
          context: context,
          english: ContentLocaleResolver.isEnglish(locale),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_joinError(error, locale))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final band = profile?.placementPublicResult;
    final levelOk = liveTalkCanSpeak(band, widget.room.minSpeakLevel);
    final speakTrials =
        ref.watch(featureFlagsProvider).valueOrNull?.officialSpeakTrials ?? 1;
    final speakGate = officialSpeakGate(
      hostLevel: widget.room.host.hostLevel,
      hostUserId: widget.room.host.userId,
      tier: ref.watch(effectiveSubscriptionProvider).tier,
      trialUsed: watchOfficialSpeakTrialUsed(ref),
      selfId: profile?.id,
      trials: speakTrials,
    );
    final canSpeak = levelOk && !widget.room.isFull;
    final speakHint = !levelOk
        ? ContentLocaleResolver.liveTalkLevelLabel(
            locale,
            widget.room.minSpeakLevel,
          )
        : widget.room.isFull
            ? ContentLocaleResolver.liveTalkFull(locale)
            : null;
    final english = ContentLocaleResolver.isEnglish(locale);
    final style = english ? AppTheme.latin : AppTheme.thai;
    final room = widget.room;
    final meta = AppTheme.latin(fontSize: 13, color: AppColors.mutedGray);
    // Same look as the banana wallet sheet and the Create Live sheet.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ContentLocaleResolver.liveTalkJoinTitle(locale),
                            style: style(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            room.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.latin(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.mic_none_rounded,
                                  size: 15, color: AppColors.mutedGray),
                              const SizedBox(width: 3),
                              Text('${room.speakerCount}/${room.speakerCap}', style: meta),
                              Text('  ·  ', style: meta),
                              const Icon(Icons.headphones_outlined,
                                  size: 15, color: AppColors.mutedGray),
                              const SizedBox(width: 3),
                              Text(
                                '${room.listenerCount}/${room.listenerCap}',
                                style: meta,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: AppColors.creamBackground,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: AppColors.charcoal,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _JoinOption(
                          icon: Icons.mic_none_rounded,
                          title: ContentLocaleResolver.liveTalkJoinSpeak(locale),
                          subtitle: speakHint ??
                              (speakGate.show
                                  ? officialSpeakTrialLabel(
                                      english: english,
                                      trialUsed: speakGate.trialUsed,
                                      trials: speakTrials,
                                    )
                                  : null),
                          showPro: speakGate.show,
                          english: english,
                          enabled: canSpeak && !_joining,
                          onTap: () {
                            if (speakGate.show && speakGate.trialUsed) {
                              showLiveTalkSpeakProSheet(
                                context: context,
                                english: english,
                              );
                              return;
                            }
                            _join('speaker');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _JoinOption(
                          icon: Icons.headphones_outlined,
                          title: ContentLocaleResolver.liveTalkJoinListen(locale),
                          subtitle: widget.room.isListenerFull
                              ? ContentLocaleResolver.liveTalkFull(locale)
                              : null,
                          english: english,
                          enabled: !widget.room.isListenerFull && !_joining,
                          onTap: () => _join('listener'),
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
  }
}

class _JoinOption extends StatelessWidget {
  const _JoinOption({
    required this.icon,
    required this.title,
    required this.english,
    required this.enabled,
    required this.onTap,
    this.subtitle,
    this.showPro = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool showPro;
  final bool english;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final hint = subtitle;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 16),
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Column(
                  children: [
                    const SizedBox(height: 4),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.levelCardYellow,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: AppColors.charcoal, size: 24),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: style(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.charcoal,
                      ),
                    ),
                    if (hint != null && hint.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      if (showPro)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3C4),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            hint,
                            textAlign: TextAlign.center,
                            style: style(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF5D4037),
                            ),
                          ),
                        )
                      else
                        Text(
                          hint,
                          textAlign: TextAlign.center,
                          style: style(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mutedGray,
                          ),
                        ),
                    ],
                  ],
                ),
                if (showPro)
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: ProPill(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
