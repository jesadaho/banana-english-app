import '../../../domain/entities/entities.dart';

String _normalizeLine(String text) {
  return text
      .toLowerCase()
      .replaceAll(RegExp('[“”"\']'), '')
      .replaceAll(RegExp(r'[.!?…,]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _isSpeakable(String text) {
  final trimmed = text.trim();
  if (trimmed.length < 2) return false;
  return !trimmed.contains('…') && !trimmed.contains('...');
}

String _pronunciationFor(SimulationConfig config, String sentence) {
  final key = _normalizeLine(sentence);
  for (final item in config.vocabDrill) {
    if (_normalizeLine(item.word) == key &&
        item.pronunciation.trim().isNotEmpty) {
      return item.pronunciation.trim();
    }
  }
  return '';
}

/// Lines for คิดคำไม่ออก. The expected answer for the next open goal comes first.
List<HintOption> conversationExpectedHints(
  SimulationConfig config,
  Map<String, bool> checkpoints,
) {
  var index = -1;
  for (var i = 0; i < config.successCriteria.length; i++) {
    if (checkpoints[config.successCriteria[i]] == true) continue;
    index = i;
    break;
  }
  if (index < 0) index = config.successCriteria.length - 1;
  if (index < 0) return const [];

  final goalId = config.successCriteria[index];
  final label =
      index < config.goalsTh.length && config.goalsTh[index].trim().isNotEmpty
          ? config.goalsTh[index].trim()
          : 'ประโยคนี้';
  final alignedVocab =
      config.vocabDrill.length == config.successCriteria.length &&
              index < config.vocabDrill.length
          ? config.vocabDrill[index].word.trim()
          : '';
  final example = index < config.goalExamples.length &&
          config.goalExamples[index].trim().isNotEmpty
      ? config.goalExamples[index].trim()
      : alignedVocab;
  final hint = index < config.goalHints.length ? config.goalHints[index] : null;
  final model = hint?.modelEn.trim() ?? '';

  final lines = <({String label, String sentence})>[];
  void push(String sentence, String lineLabel) {
    final trimmed = sentence.trim();
    if (!_isSpeakable(trimmed)) return;
    final key = _normalizeLine(trimmed);
    if (lines.any((line) => _normalizeLine(line.sentence) == key)) return;
    lines.add((label: lineLabel, sentence: trimmed));
  }

  push(example, label);
  push(model,
      hint?.intentTh.trim().isNotEmpty == true ? hint!.intentTh.trim() : label);

  return [
    for (var i = 0; i < lines.length; i++)
      HintOption(
        id: 'expected_${goalId}_$i',
        label: lines[i].label,
        sentenceEn: lines[i].sentence,
        pronunciation: _pronunciationFor(config, lines[i].sentence),
      ),
  ];
}
