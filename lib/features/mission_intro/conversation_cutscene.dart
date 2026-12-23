import '../conversation_films/conversation_film.dart';

/// Clips that should play even when the loaded path omits `cutsceneUrl`.
const publishedCutsceneUrls = <String, String>{
  'a2_c01n09':
      'https://banana-english-cutscenes.b-cdn.net/conversation-cutscenes/a2_c01n09.mp4?v=2',
};

/// Clip played after warmup pronunciation, or right after the intro when
/// that mission has no warmup. Returns null when there is neither a clip nor a
/// drawn [ConversationFilm].
String? conversationCutsceneAfterIntro({
  required String simulationId,
  required String? cutsceneUrl,
  required bool isDailyMission,
}) {
  final fromPath = cutsceneUrl?.trim() ?? '';
  final resolved =
      fromPath.isNotEmpty ? fromPath : publishedCutsceneUrls[simulationId];
  final drawn = ConversationFilm.forSimulation(simulationId) != null;
  if (!drawn && (resolved == null || resolved.isEmpty)) return null;
  if (!isDailyMission) return '/mission/$simulationId/cutscene';
  return '/mission/$simulationId/cutscene?daily=1';
}
