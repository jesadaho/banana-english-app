import 'package:banana_english/features/streak/domain/speaking_tree_stage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the latest unlocked tree stage between milestones', () {
    expect(speakingTreeStageFor(1).milestoneDay, 1);
    expect(speakingTreeStageFor(2).milestoneDay, 1);
    expect(speakingTreeStageFor(10).milestoneDay, 7);
    expect(speakingTreeStageFor(59).milestoneDay, 30);
    expect(speakingTreeStageFor(365).milestoneDay, 100);
  });

  test('only exact celebration days are milestones', () {
    expect(isSpeakingTreeMilestone(3), isTrue);
    expect(isSpeakingTreeMilestone(100), isTrue);
    expect(isSpeakingTreeMilestone(10), isFalse);
    expect(isSpeakingTreeMilestone(101), isFalse);
  });

  test('special scenes appear only on their celebration day', () {
    expect(speakingTreeStageFor(30).sceneAsset(30), contains('scene-day30'));
    expect(speakingTreeStageFor(31).sceneAsset(31), contains('scene-daytime'));
    expect(speakingTreeStageFor(60).sceneAsset(60), contains('scene-day60'));
    expect(speakingTreeStageFor(100).sceneAsset(100), contains('scene-day100'));
  });
}
