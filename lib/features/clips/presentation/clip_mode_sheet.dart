import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/clip_models.dart';
import 'clips_style.dart';

/// Design 02: pick how to practise this clip. Short list, no long copy.
Future<ClipMode?> showClipModeSheet(
  BuildContext context, {
  required ClipCard clip,
  required bool english,
}) {
  return showModalBottomSheet<ClipMode>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final style = english ? AppTheme.latin : AppTheme.thai;
      Widget row(ClipMode mode, IconData icon, Color color, String title,
          String sub, ClipModeProgress? p) {
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: ClipColors.line, width: 1.5),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.of(sheetContext).pop(mode),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: color, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: style(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: ClipColors.ink,
                            ),
                          ),
                          Text(
                            sub,
                            style: style(fontSize: 12, color: ClipColors.muted),
                          ),
                        ],
                      ),
                    ),
                    if (p != null && p.done > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          p.completed ? '✓' : '${p.done}/${p.total}',
                          style: AppTheme.latin(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: p.completed
                                ? ClipColors.green
                                : ClipColors.brown,
                          ),
                        ),
                      ),
                    const Icon(Icons.chevron_right_rounded,
                        color: Color(0xFFC9BBAA)),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEEEE),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${clip.title.toUpperCase()} · ${clip.level}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.latin(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF9B8063),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: english ? 'Close' : 'ปิด',
                  ),
                ],
              ),
              Text(
                english ? 'How do you want to practise?' : 'วันนี้อยากฝึกแบบไหน?',
                style: style(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: ClipColors.brown,
                ),
              ),
              const SizedBox(height: 6),
              row(
                ClipMode.watch,
                Icons.play_circle_outline_rounded,
                ClipColors.brown,
                english ? 'Watch' : 'ดูคลิป',
                english ? 'With EN/TH subtitles' : 'ดูพร้อมซับ EN/TH',
                null,
              ),
              row(
                ClipMode.dictation,
                Icons.headphones_rounded,
                ClipColors.blue,
                english ? 'Dictation' : 'ฝึกฟัง',
                english ? 'Listen, then build the line' : 'ฟังแล้วเรียงคำที่ได้ยิน',
                clip.progressFor(ClipMode.dictation),
              ),
              row(
                ClipMode.shadowing,
                Icons.mic_rounded,
                const Color(0xFFE8B800),
                english ? 'Shadowing' : 'พูดตาม',
                english ? 'Say each line, get a score' : 'พูดตามทีละประโยค',
                clip.progressFor(ClipMode.shadowing),
              ),
            ],
          ),
        ),
      );
    },
  );
}
