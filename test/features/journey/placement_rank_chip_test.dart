import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/features/journey/presentation/widgets/placement_rank_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(int? betterThan) => ProviderScope(
      overrides: [
        placementBetterThanPercentProvider
            .overrideWith((ref) async => betterThan),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Center(child: PlacementRankChip(locale: ContentLocale.th)),
        ),
      ),
    );

void main() {
  test('Seed is the only band without a percentile', () {
    expect(showsPlacementRank(null), isFalse);
    expect(showsPlacementRank(''), isFalse);
    expect(showsPlacementRank('Seed'), isFalse);
    expect(showsPlacementRank('Seed+'), isTrue);
    expect(showsPlacementRank('Seed++'), isTrue);
    expect(showsPlacementRank('A1'), isTrue);
  });

  testWidgets('shows Top X% and explains it on tap', (tester) async {
    await tester.pumpWidget(_host(75));
    await tester.pumpAndSettle();

    expect(find.text('Top 25%'), findsOneWidget);
    await tester.tap(find.text('Top 25%'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'คุณมีคะแนนสูงกว่า 75% ของผู้ที่ทำ Placement Test ใน Banana English',
      ),
      findsOneWidget,
    );
  });

  testWidgets('hidden without a rank', (tester) async {
    await tester.pumpWidget(_host(null));
    await tester.pumpAndSettle();
    expect(find.textContaining('Top'), findsNothing);
  });
}
