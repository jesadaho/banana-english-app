import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/learn/presentation/widgets/foundation_map/path_tutorial.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decidePathTutorialGate', () {
    test('hides before onboarding completes', () {
      expect(
        decidePathTutorialGate(
          onboardingCompleted: false,
          tutorialDone: false,
          referralPresenting: false,
          pathProgressKnown: true,
          hasCompletedPathNode: false,
        ),
        PathTutorialGateDecision.hide,
      );
    });

    test('hides when already done', () {
      expect(
        decidePathTutorialGate(
          onboardingCompleted: true,
          tutorialDone: true,
          referralPresenting: false,
          pathProgressKnown: true,
          hasCompletedPathNode: false,
        ),
        PathTutorialGateDecision.hide,
      );
    });

    test('marks done when a path node is already complete', () {
      expect(
        decidePathTutorialGate(
          onboardingCompleted: true,
          tutorialDone: false,
          referralPresenting: false,
          pathProgressKnown: true,
          hasCompletedPathNode: true,
        ),
        PathTutorialGateDecision.markDoneAndHide,
      );
    });

    test('waits while referral rewards are presenting', () {
      expect(
        decidePathTutorialGate(
          onboardingCompleted: true,
          tutorialDone: false,
          referralPresenting: true,
          pathProgressKnown: true,
          hasCompletedPathNode: false,
        ),
        PathTutorialGateDecision.wait,
      );
    });

    test('debug replay shows even after done or completed nodes', () {
      expect(
        decidePathTutorialGate(
          onboardingCompleted: true,
          tutorialDone: true,
          referralPresenting: false,
          pathProgressKnown: true,
          hasCompletedPathNode: true,
          debugReplay: true,
        ),
        PathTutorialGateDecision.show,
      );
    });

    test('root overlay is allowed only on the visible Train tab', () {
      expect(
        pathTutorialOverlayAllowed(tabVisible: true, locationPath: '/train'),
        isTrue,
      );
      expect(
        pathTutorialOverlayAllowed(tabVisible: false, locationPath: '/train'),
        isFalse,
      );
      expect(
        pathTutorialOverlayAllowed(tabVisible: true, locationPath: '/games'),
        isFalse,
      );
      expect(
        pathTutorialOverlayAllowed(
          tabVisible: true,
          locationPath: '/games/emoji-speak',
        ),
        isFalse,
      );
    });

    test('shows for a new onboarded learner with empty path', () {
      expect(
        decidePathTutorialGate(
          onboardingCompleted: true,
          tutorialDone: false,
          referralPresenting: false,
          pathProgressKnown: true,
          hasCompletedPathNode: false,
        ),
        PathTutorialGateDecision.show,
      );
    });
  });

  group('pathTutorialSteps', () {
    test('Pro Max skips the banana step', () {
      final ids = pathTutorialStepIds(
        includeBanana: false,
        includeSkipChapter: true,
      );
      expect(ids, [
        PathTutorialStepId.path,
        PathTutorialStepId.skipChapter,
        PathTutorialStepId.firstLesson,
      ]);
    });

    test('banana copy uses BananaTicketRules, not hardcoded 5/4', () {
      const rules = BananaTicketRules(
        dailyDrop: 9,
        maxBalance: 15,
        missionCost: 1,
        refillHours: 2,
      );
      final steps = pathTutorialSteps(
        english: false,
        includeBanana: true,
        includeSkipChapter: true,
        bananaRules: rules,
      );
      final banana = steps.firstWhere((s) => s.id == PathTutorialStepId.banana);
      expect(banana.body, contains('15'));
      expect(banana.body, contains('2'));
      expect(banana.body, isNot(contains('สูงสุด 5 ลูก')));
    });
  });
}
