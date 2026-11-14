import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../data/live_talk_repository.dart';
import '../live_talk_access.dart';
import '../live_talk_routes.dart';

Future<void> showLiveTalkCreateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    builder: (_) => const LiveTalkCreateSheet(),
  );
}

abstract final class _C {
  static const ink = AppColors.charcoal;
  static const body = AppColors.textSecondary;
  static const muted = AppColors.mutedGray;
  static const line = AppColors.cardBorder;
}

class LiveTalkCreateSheet extends ConsumerStatefulWidget {
  const LiveTalkCreateSheet({super.key});

  @override
  ConsumerState<LiveTalkCreateSheet> createState() =>
      _LiveTalkCreateSheetState();
}

class _LiveTalkCreateSheetState extends ConsumerState<LiveTalkCreateSheet> {
  static const _defaultTitle = 'Student talk';

  final _title = TextEditingController(text: _defaultTitle);
  final _description = TextEditingController();
  String _level = 'listen_all';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || _title.text.trim().isEmpty) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final result = await ref.read(liveTalkRepositoryProvider).createRoom(
            title: _title.text.trim(),
            description: _description.text.trim(),
            minSpeakLevel: _level,
          );
      ref.invalidate(liveTalkRoomsProvider);
      if (!mounted) return;
      navigator.pop();
      router.push(
        LiveTalkRoutes.room(result.room.id),
        extra: LiveTalkRoomArgs(
          roomId: result.room.id,
          role: result.role.isEmpty ? 'host' : result.role,
          livekitUrl: result.livekitUrl,
          token: result.token,
          title: result.room.title,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      final english =
          ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            english
                ? 'Couldn’t create the room. Try again.'
                : 'สร้างห้องไม่ได้ ลองอีกครั้ง',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final style = english ? AppTheme.latin : AppTheme.thai;
    final canCreate = liveTalkCanCreate(
          ref.watch(userProfileProvider).valueOrNull,
          environment: ref.watch(apiEnvironmentProvider),
        ) &&
        liveTalkVisible(ref.watch(featureFlagsProvider).valueOrNull);
    final ready = canCreate && !_saving && _title.text.trim().isNotEmpty;

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            text,
            style:
                style(fontSize: 14, fontWeight: FontWeight.w700, color: _C.ink),
          ),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              16,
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
                    color: _C.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.liveTalkCreateTitle(locale),
                      style: style(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _C.ink,
                      ),
                    ),
                  ),
                  Material(
                    color: AppColors.creamBackground,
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
                          color: _C.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              label(ContentLocaleResolver.liveTalkTopicField(locale)),
              TextField(
                controller: _title,
                maxLength: 50,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                style: style(fontSize: 14, color: _C.ink),
                decoration: _fieldDecoration(
                  style,
                  hint:
                      english ? 'e.g. Weekend plans' : 'เช่น คุยเรื่องวันหยุด',
                ),
              ),
              label(ContentLocaleResolver.liveTalkLevelField(locale)),
              Row(
                children: [
                  Expanded(
                    child: _LevelChip(
                      label: ContentLocaleResolver.liveTalkLevelEveryone(locale),
                      selected: _level == 'listen_all',
                      onTap: () => setState(() => _level = 'listen_all'),
                      english: english,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _LevelChip(
                      label: ContentLocaleResolver.liveTalkLevelA1(locale),
                      selected: _level == 'a1',
                      onTap: () => setState(() => _level = 'a1'),
                      english: english,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _LevelChip(
                      label: ContentLocaleResolver.liveTalkLevelA2(locale),
                      selected: _level == 'a2',
                      onTap: () => setState(() => _level = 'a2'),
                      english: english,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              label(ContentLocaleResolver.liveTalkDescriptionField(locale)),
              TextField(
                controller: _description,
                maxLength: 160,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                style: style(fontSize: 14, color: _C.ink),
                decoration: _fieldDecoration(
                  style,
                  hint: english
                      ? 'What will you talk about?'
                      : 'ชวนคุยเรื่องอะไร',
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: AppColors.creamBackground,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _C.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HintRow(
                      icon: Icons.mic_none_rounded,
                      text: english
                          ? 'Up to 8 speakers, host included'
                          : 'พูดได้สูงสุด 8 คน รวม Host',
                      english: english,
                    ),
                    const SizedBox(height: 4),
                    _HintRow(
                      icon: Icons.headphones_outlined,
                      text: english
                          ? 'Up to 50 listeners'
                          : 'ผู้ฟังได้สูงสุด 50 คน',
                      english: english,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: _saving
                    ? (english ? 'Starting…' : 'กำลังเริ่ม…')
                    : ContentLocaleResolver.liveTalkStart(locale),
                enabled: ready,
                onPressed: _submit,
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration(
  TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    FontStyle? fontStyle,
    double? letterSpacing,
  }) style, {
  String? hint,
}) {
  OutlineInputBorder border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: style(fontSize: 14, color: _C.muted),
    counterStyle: style(fontSize: 10, color: _C.muted),
    filled: true,
    fillColor: AppColors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: border(_C.line),
    enabledBorder: border(_C.line),
    focusedBorder: border(AppColors.bananaYellow, width: 1.6),
  );
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.english,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Material(
      color: selected ? AppColors.levelCardYellow : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(
          color: selected ? AppColors.bananaYellow : _C.line,
          width: selected ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: SizedBox(
          height: 44,
          child: Center(
            child: Text(
              label,
              style: style(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? _C.ink : _C.body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HintRow extends StatelessWidget {
  const _HintRow({
    required this.icon,
    required this.text,
    required this.english,
  });

  final IconData icon;
  final String text;
  final bool english;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _C.muted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: (english ? AppTheme.latin : AppTheme.thai)(
              fontSize: 13,
              color: _C.body,
            ),
          ),
        ),
      ],
    );
  }
}
