/// One Explain It target (emoji → describe in English).
class ExplainItItem {
  const ExplainItItem({
    required this.id,
    required this.targetEn,
    required this.emoji,
    required this.exampleDescriptionEn,
    this.sentenceStructure,
  });

  final String id;
  final String targetEn;
  final String emoji;
  final String exampleDescriptionEn;
  final String? sentenceStructure;

  factory ExplainItItem.fromJson(Map<String, dynamic> json) {
    return ExplainItItem(
      id: json['id'] as String,
      targetEn: json['targetEn'] as String,
      emoji: json['emoji'] as String,
      exampleDescriptionEn: json['exampleDescriptionEn'] as String,
      sentenceStructure: json['sentenceStructure'] as String?,
    );
  }
}
