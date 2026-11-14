import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../games/presentation/games_above_course_card.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/selected_learn_course_tab.dart';
import '../../learn/presentation/widgets/foundation_map/path_tutorial.dart';
import '../domain/onboarding_v2_state.dart';
import '../domain/onboarding_version.dart';

/// Debug-only: one Level Test outcome to preview (result screen → landing →
/// tutorial / Games card). Nothing is saved to the server.
class DebugPlacementPreset {
  const DebugPlacementPreset({
    required this.label,
    required this.band,
    required this.resultLabel,
    required this.recommendationType,
    this.pathId,
    this.chapterId,
    this.nodeId,
    this.appRoute,
    this.intendedNextLevel,
  });

  final String label;
  final String band;
  final String resultLabel;
  final String recommendationType;
  final String? pathId;
  final String? chapterId;
  final String? nodeId;
  final String? appRoute;
  final String? intendedNextLevel;

  Map<String, dynamic> toPayload() => {
        'debugPreview': true,
        'publicResult': band,
        'resultLabel': resultLabel,
        'resultStatus': 'completed',
        'recommendationType': recommendationType,
        'recommendedPathId': pathId,
        'recommendedChapterId': chapterId,
        'recommendedNodeId': nodeId,
        'recommendedAppRoute': appRoute,
        'intendedNextLevel': intendedNextLevel,
        'progressScores': const <int?>[],
        'questionResults': const <Map<String, dynamic>>[],
      };
}

/// Mirrors API placement v3.0 routing (placement-catalog.ts).
const debugPlacementPresets = <DebugPlacementPreset>[
  DebugPlacementPreset(
    label: 'Seed · เริ่มบท 1',
    band: 'Seed',
    resultLabel: 'Seed · พร้อมเติบโต',
    recommendationType: 'course_start',
    pathId: 'foundation_v7',
    chapterId: 'v7_u01',
    nodeId: 'v7_u01n01',
  ),
  DebugPlacementPreset(
    label: 'Seed+ · เริ่มบท 4',
    band: 'Seed+',
    resultLabel: 'Seed+ · มีพื้นฐานแล้ว',
    recommendationType: 'chapter_start',
    pathId: 'foundation_v7',
    chapterId: 'v7_u04',
    nodeId: 'v7_u04n08',
  ),
  DebugPlacementPreset(
    label: 'Seed++ · เริ่มบท 9',
    band: 'Seed++',
    resultLabel: 'Seed++ · พื้นฐานแน่น พร้อมต่อยอด',
    recommendationType: 'chapter_start',
    pathId: 'foundation_v7',
    chapterId: 'v7_u09',
    nodeId: 'v7_u09n01',
  ),
  DebugPlacementPreset(
    label: 'A1 · Adventure A2 บท 1',
    band: 'A1',
    resultLabel: 'A1 · พื้นฐานพร้อมแล้ว',
    recommendationType: 'course_start',
    pathId: 'adventure_a2',
    chapterId: 'a2_c01',
    nodeId: 'a2_c01n01',
  ),
  DebugPlacementPreset(
    label: 'A1+ · Adventure A2 บท 9',
    band: 'A1+',
    resultLabel: 'A1+ · พร้อมต่อยอดสู่ A2',
    recommendationType: 'chapter_start',
    pathId: 'adventure_a2',
    chapterId: 'a2_c09',
    nodeId: 'a2_c09n01',
  ),
  DebugPlacementPreset(
    label: 'A2 · หน้าเกม (คอร์ส B1 กำลังมา)',
    band: 'A2',
    resultLabel: 'A2 · พร้อมต่อยอด',
    recommendationType: 'coming_soon',
    appRoute: '/games',
    intendedNextLevel: 'B1',
  ),
  DebugPlacementPreset(
    label: 'B1 · หน้าเกม (คอร์ส B2 กำลังมา)',
    band: 'B1',
    resultLabel: 'B1 · สนทนาและเล่าเรื่องได้',
    recommendationType: 'coming_soon',
    appRoute: '/games',
    intendedNextLevel: 'B2',
  ),
];

/// Debug sheet: pick a band, see its result screen, then its landing.
Future<void> showDebugPlacementPreviewSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final preset = await showModalBottomSheet<DebugPlacementPreset>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'ดูผล Level test + tutorial ตามระดับ (ไม่บันทึก)',
              style: AppTheme.thai(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          for (final p in debugPlacementPresets)
            ListTile(
              title: Text(p.label, style: AppTheme.thai()),
              onTap: () => Navigator.of(sheetContext).pop(p),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.restart_alt),
            title: Text(
              'ล้าง preview (กลับไปใช้ความคืบหน้าจริง)',
              style: AppTheme.thai(),
            ),
            onTap: () {
              ref.read(debugPlacementEntryOverrideProvider.notifier).state =
                  null;
              ref.read(debugPlacementBandOverrideProvider.notifier).state =
                  null;
              Navigator.of(sheetContext).pop();
            },
          ),
        ],
      ),
    ),
  );
  if (preset == null || !context.mounted) return;
  ref.read(onboardingV2Provider.notifier).setPlacementResult(
        preset.resultLabel,
        payload: preset.toPayload(),
      );
  context.push('${OnboardingV2Routes.placementResult}?from=debug');
}

/// After a debug preview result: open the landing that band would get and
/// replay its tutorial (Path tutorial on Learn, the A2 / B1 card on Games).
Future<void> openDebugPlacementLanding(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> payload,
) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final route = payload['recommendedAppRoute'] as String?;
  if (route == '/games') {
    ref.read(debugPlacementEntryOverrideProvider.notifier).state = null;
    ref.read(debugPlacementBandOverrideProvider.notifier).state =
        payload['publicResult'] as String?;
    if (!context.mounted) return;
    context.go('/games');
    return;
  }
  ref.read(debugPlacementBandOverrideProvider.notifier).state = null;
  final pathId = payload['recommendedPathId'] as String?;
  final nodeId = payload['recommendedNodeId'] as String?;
  ref.read(debugPlacementEntryOverrideProvider.notifier).state =
      pathId == null || nodeId == null ? null : (pathId: pathId, nodeId: nodeId);
  await ref.read(selectedLearnCourseTabProvider.notifier).select(
        pathId == 'adventure_a2' ? 'everyday_english' : 'basics',
      );
  await prefs.setBool(AppConstants.pathTutorialDebugReplayKey, true);
  await prefs.setBool(AppConstants.pathTutorialDoneKey, false);
  ref.read(pathTutorialReplayTickProvider.notifier).state++;
  if (!context.mounted) return;
  context.go('/train');
}
