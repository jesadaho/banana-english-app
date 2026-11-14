import '../constants/app_constants.dart';

bool isSimulationChatKey(String chatKey) {
  return chatKey.startsWith(AppConstants.simulationTopicPrefix);
}

String? simulationIdFromChatKey(String chatKey) {
  if (!isSimulationChatKey(chatKey)) return null;
  return chatKey.substring(AppConstants.simulationTopicPrefix.length);
}

String simulationChatKey(String simulationId) {
  return '${AppConstants.simulationTopicPrefix}$simulationId';
}

bool isLessonChatKey(String chatKey) {
  return chatKey.startsWith(AppConstants.lessonTopicPrefix);
}

String? lessonIdFromChatKey(String chatKey) {
  if (!isLessonChatKey(chatKey)) return null;
  return chatKey.substring(AppConstants.lessonTopicPrefix.length);
}

String lessonChatKey(String lessonId) {
  return '${AppConstants.lessonTopicPrefix}$lessonId';
}

bool isScenarioChatKey(String chatKey) {
  return chatKey.startsWith(AppConstants.scenarioTopicPrefix);
}

String? scenarioIdFromChatKey(String chatKey) {
  if (!isScenarioChatKey(chatKey)) return null;
  return chatKey.substring(AppConstants.scenarioTopicPrefix.length);
}

String scenarioChatKey(String scenarioId) {
  return '${AppConstants.scenarioTopicPrefix}$scenarioId';
}
