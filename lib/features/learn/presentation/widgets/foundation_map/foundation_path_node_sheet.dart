import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/analytics/analytics_events.dart';
import '../../../../../core/analytics/analytics_service.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../domain/foundation_path.dart';
import 'foundation_path_layout.dart';

Future<void> showFoundationPathNodeSheet({
  required BuildContext context,
  required FoundationPathNode node,
  required FoundationMapNodeVisual visual,
  required AnalyticsService analytics,
  bool unlocked = true,
}) {
  final canOpen = FoundationPathLayout.canOpen(
    visual,
    node,
    unlocked: unlocked,
  );
  final action = FoundationPathLayout.sheetActionLabel(
    visual,
    unlocked: unlocked,
  );
  final desc =
      '${FoundationPathLayout.typeLabel(node.type)} · ${node.titleTh} · ${FoundationPathLayout.durationLabel(node)}';

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                node.titleEn,
                textAlign: TextAlign.center,
                style: AppTheme.latin(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: FoundationPathLayout.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                desc,
                textAlign: TextAlign.center,
                style: AppTheme.thai(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF777777),
                  height: 1.4,
                ),
              ),
              if (visual == FoundationMapNodeVisual.completed) ...[
                const SizedBox(height: 10),
                Text(
                  'ใช้กล้วย 1 ลูก จบแล้วต่อ streak ได้',
                  textAlign: TextAlign.center,
                  style: AppTheme.thai(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF777777),
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 17),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    if (!canOpen) return;
                    analytics.log(
                      AnalyticsEvents.lessonCardClicked,
                      {
                        AnalyticsParams.lessonId: node.id,
                        AnalyticsParams.chapterId:
                            learnCourseAnalyticsId(node.id),
                      },
                    );
                    context.push(FoundationPath.routeForNode(node));
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC21C),
                    foregroundColor: FoundationPathLayout.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: AppTheme.thai(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(action),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
