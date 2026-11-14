import 'package:banana_english/features/learn/domain/around_town_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('coffee teaching bar is 6 beats, not maxTurns 24', () {
    expect(aroundTownProgressMaxFor('ee_around_town_coffee'), 6);
    expect(
      aroundTownFallbackProgressStep(
        progressMax: 6,
        currentTurn: 4,
        extraTurns: 0,
        isClosingTurn: false,
        hasRoleplayIntro: true,
        inActiveRoleplay: false,
      ),
      5,
    );
  });

  test('active roleplay hides the teaching bar', () {
    expect(
      aroundTownFallbackProgressStep(
        progressMax: 6,
        currentTurn: 8,
        extraTurns: 2,
        isClosingTurn: false,
        hasRoleplayIntro: false,
        inActiveRoleplay: true,
      ),
      isNull,
    );
  });

  test('celebrate fills the bar', () {
    expect(
      aroundTownFallbackProgressStep(
        progressMax: 6,
        currentTurn: 12,
        extraTurns: 4,
        isClosingTurn: true,
        hasRoleplayIntro: false,
        inActiveRoleplay: false,
      ),
      6,
    );
  });
}
