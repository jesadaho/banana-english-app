import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/device_tts_voice.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

Future<void> showDeviceTtsVoiceSheet(
  BuildContext context, {
  required bool thai,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _DeviceTtsVoiceSheet(thai: thai),
  );
}

class _DeviceTtsVoiceSheet extends ConsumerStatefulWidget {
  const _DeviceTtsVoiceSheet({required this.thai});

  final bool thai;

  @override
  ConsumerState<_DeviceTtsVoiceSheet> createState() =>
      _DeviceTtsVoiceSheetState();
}

class _DeviceTtsVoiceSheetState extends ConsumerState<_DeviceTtsVoiceSheet> {
  late Future<List<DeviceTtsVoice>> _voicesFuture;
  String? _previewingId;

  @override
  void initState() {
    super.initState();
    _loadVoices();
  }

  void _loadVoices() {
    final tts = ref.read(ttsServiceProvider);
    _voicesFuture = tts.listDeviceVoices(
      localePrefix: widget.thai ? 'th' : 'en',
    );
  }

  Future<void> _preview(DeviceTtsVoice voice) async {
    setState(() => _previewingId = voice.storageId);
    try {
      await ref.read(ttsServiceProvider).previewVoice(
            voice,
            thai: widget.thai,
          );
    } finally {
      if (mounted) setState(() => _previewingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(deviceTtsVoiceProvider);
    final selected = widget.thai ? prefs.thai : prefs.english;
    final title =
        widget.thai ? 'เสียงไทย (Device TTS)' : 'English voice (Device TTS)';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: AppTheme.latin(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.charcoal,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'ใช้กับโหมดเสียงเครื่องเท่านั้น',
              style: AppTheme.thai(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: FutureBuilder<List<DeviceTtsVoice>>(
                future: _voicesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Text(
                      'โหลดรายชื่อเสียงไม่สำเร็จ: ${snapshot.error}',
                      style: AppTheme.thai(fontSize: 14),
                    );
                  }
                  final voices = snapshot.data ?? const [];
                  if (voices.isEmpty) {
                    return Text(
                      'ไม่พบเสียงบนอุปกรณ์นี้',
                      style: AppTheme.thai(fontSize: 14),
                    );
                  }

                  return ListView(
                    shrinkWrap: true,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Auto (ค่าเริ่มต้น)',
                          style: AppTheme.thai(fontSize: 16),
                        ),
                        trailing: selected == null
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.bananaYellow,
                              )
                            : null,
                        onTap: () async {
                          final notifier =
                              ref.read(deviceTtsVoiceProvider.notifier);
                          if (widget.thai) {
                            await notifier.setThai(null);
                          } else {
                            await notifier.setEnglish(null);
                          }
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      ),
                      ...voices.map((voice) {
                        final isSelected = selected == voice;
                        final isPreviewing = _previewingId == voice.storageId;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            voice.displayLabel,
                            style: AppTheme.latin(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed:
                                    isPreviewing ? null : () => _preview(voice),
                                icon: isPreviewing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.volume_up_rounded),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.bananaYellow,
                                ),
                            ],
                          ),
                          onTap: () async {
                            final notifier =
                                ref.read(deviceTtsVoiceProvider.notifier);
                            if (widget.thai) {
                              await notifier.setThai(voice);
                            } else {
                              await notifier.setEnglish(voice);
                            }
                            if (context.mounted) Navigator.of(context).pop();
                          },
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
