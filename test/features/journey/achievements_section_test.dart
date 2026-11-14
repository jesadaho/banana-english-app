import 'dart:io';

import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/core/theme/app_text_scale.dart';
import 'package:banana_english/core/theme/app_colors.dart';
import 'package:banana_english/core/widgets/app_page_header.dart';
import 'package:banana_english/features/journey/presentation/achievements_screen.dart';
import 'package:banana_english/features/journey/presentation/widgets/achievement_badge.dart';
import 'package:banana_english/features/journey/presentation/widgets/achievement_tile_metrics.dart';
import 'package:banana_english/features/journey/presentation/widgets/achievements_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget tests fall back to a monospace test font whose glyphs are all one em
/// wide, which makes any width or line-height assertion meaningless. Load the
/// real family so the strip is measured the way it renders on a device.
Future<void> _loadAppFont() async {
  final loader = FontLoader('Mitr');
  for (final path in const [
    'assets/fonts/Mitr-Regular.ttf',
    'assets/fonts/Mitr-Bold.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.sublistView(b)),
    );
  }
  await loader.load();
}

Achievement _achievement({
  required String id,
  required String titleEn,
  int progress = 5,
  int target = 20,
  bool isUnlocked = false,
  bool isClaimed = false,
  AchievementReward? reward,
  AchievementRarity rarity = AchievementRarity.common,
}) {
  return Achievement(
    achievementId: id,
    category: AchievementCategory.learning,
    rarity: rarity,
    isClaimed: isClaimed,
    reward: reward,
    titleEn: titleEn,
    titleTh: titleEn,
    descriptionEn: '',
    descriptionTh: '',
    iconKey: 'star',
    target: target,
    progress: progress,
    isUnlocked: isUnlocked,
  );
}

/// Titles long enough to have been clipped by the old fixed-width row.
final _items = [
  _achievement(id: 'beginner', titleEn: 'Beginner', progress: 12, target: 15),
  _achievement(id: 'scholar', titleEn: 'Scholar', progress: 12, target: 20),
  _achievement(
    id: 'conversation_master',
    titleEn: 'Conversation Master',
    progress: 30,
    target: 50,
  ),
  _achievement(
    id: 'banana_graduate',
    titleEn: 'Banana Graduate',
    progress: 12,
    target: 30,
  ),
  _achievement(id: 'smooth', titleEn: 'Smooth Speaker', progress: 4),
  _achievement(id: 'bookworm', titleEn: 'Bookworm', progress: 3),
  _achievement(id: 'talkative', titleEn: 'Talkative', progress: 2),
  _achievement(id: 'study_time', titleEn: 'Study Time', progress: 1),
];

Override _achievementsOverride(List<Achievement> items) {
  return achievementsProvider.overrideWith(
    (ref) async => AchievementsSummary(
      unlockedCount: items.where((a) => a.isUnlocked).length,
      totalCount: items.length,
      items: items,
    ),
  );
}

Widget _harness(List<Achievement> items) {
  return ProviderScope(
    overrides: [_achievementsOverride(items)],
    child: MaterialApp(
      // The real app caps the OS font scale here, so tests must too.
      builder: AppTextScale.capBuilder,
      home: Scaffold(
        body: Builder(
          // Mirrors how JourneyScreen pads the section.
          builder: (context) => Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppPageHeaderMetrics.horizontalPaddingOf(context),
            ),
            child: const AchievementsSection(locale: ContentLocale.en),
          ),
        ),
      ),
    ),
  );
}

Future<Widget> _screenHarness(List<Achievement> items) async {
  SharedPreferences.setMockInitialValues({'content_locale': 'en'});
  final prefs = await SharedPreferences.getInstance();

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      _achievementsOverride(items),
    ],
    child: const MaterialApp(
      builder: AppTextScale.capBuilder,
      home: AchievementsScreen(),
    ),
  );
}

/// Mimics a device whose owner has cranked the system font size to the max.
void _useLargeSystemFont(WidgetTester tester) {
  tester.platformDispatcher.textScaleFactorTestValue = 2.0;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Every label in a badge tile is capped at two lines, so a tile that needs a
/// third line is one the user sees ellipsized.
void _expectTitlesFit(WidgetTester tester, List<String> titles) {
  for (final title in titles) {
    final finder = find.text(title);
    final widget = tester.widget<Text>(finder);
    final painter = TextPainter(
      text: TextSpan(text: widget.data, style: widget.style),
      maxLines: widget.maxLines,
      textAlign: widget.textAlign ?? TextAlign.start,
      textScaler: MediaQuery.textScalerOf(tester.element(finder)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: tester.getSize(finder).width);

    expect(
      painter.didExceedMaxLines,
      isFalse,
      reason: '"$title" still needs more than 2 lines',
    );
  }
}

/// Default test surface is 800px wide, where all eight badges happen to fit.
/// Pin a phone-sized viewport so the layout is exercised the way users see it.
void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(_loadAppFont);

  testWidgets('only earned progress is colored in the badge count',
      (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(_harness([
      _achievement(id: 'going', titleEn: 'Going', progress: 10),
      _achievement(id: 'untouched', titleEn: 'Untouched', progress: 0),
    ]));
    await tester.pumpAndSettle();

    TextSpan count(String value) => tester
        .widgetList<Text>(find.byType(Text))
        .singleWhere((text) => text.textSpan?.toPlainText() == value)
        .textSpan! as TextSpan;

    final started = count('10 / 20').children!.cast<TextSpan>();
    expect(started.first.style?.color, AppColors.achievementLearning);
    expect(started.last.style?.color, AppColors.mutedGray);

    final untouched = count('0 / 20').children!.cast<TextSpan>();
    expect(untouched.first.style?.color, AppColors.mutedGray);
    expect(untouched.last.style?.color, AppColors.mutedGray);
  });

  testWidgets('badge strip lays out without overflowing', (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(_harness(_items));
    await tester.pumpAndSettle();

    // pumpAndSettle rethrows layout overflow errors, so reaching here means
    // the fixed strip height fits the tallest tile.
    expect(tester.takeException(), isNull);
    expect(find.text('Conversation Master'), findsOneWidget);
    expect(find.text('Banana Graduate'), findsOneWidget);
  });

  testWidgets('badge titles are not truncated', (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(_harness(_items));
    await tester.pumpAndSettle();

    _expectTitlesFit(tester, ['Conversation Master', 'Banana Graduate']);
  });

  testWidgets('strip slides a page of four badges at a time', (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(_harness(_items));
    await tester.pumpAndSettle();

    final pageView = find.byType(PageView);
    final position =
        tester.state<ScrollableState>(find.byType(Scrollable).last).position;

    // First page holds four; the rest wait behind it.
    for (final title in [
      'Beginner',
      'Scholar',
      'Conversation Master',
      'Banana Graduate'
    ]) {
      expect(find.text(title).hitTestable(), findsOneWidget);
    }
    expect(find.text('Study Time').hitTestable(), findsNothing);

    await tester.fling(pageView, const Offset(-300, 0), 800);
    await tester.pumpAndSettle();

    // A page's worth of badges moved, and the swipe settled flush on the next
    // page rather than resting mid-tile.
    expect(find.text('Study Time').hitTestable(), findsOneWidget);
    expect(find.text('Beginner').hitTestable(), findsNothing);
    expect(position.pixels, tester.getSize(pageView).width);
    expect(tester.takeException(), isNull);
  });

  testWidgets('strip trades a column for width when the system font is large',
      (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(_harness(_items));
    await tester.pumpAndSettle();
    final defaultHeight = tester.getSize(find.byType(PageView)).height;

    _useLargeSystemFont(tester);
    await tester.pumpWidget(_harness(_items));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(PageView)).height,
      greaterThan(defaultHeight),
      reason: 'tiles must get taller so the enlarged labels still fit',
    );
    // Three per page now, so the fourth badge slid to the next page.
    expect(find.text('Banana Graduate').hitTestable(), findsNothing);
    _expectTitlesFit(tester, ['Conversation Master', 'Scholar']);
  });

  testWidgets('a wide screen fits five badges on a page', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_harness(_items));
    await tester.pumpAndSettle();

    expect(find.text('Smooth Speaker').hitTestable(), findsOneWidget);
    expect(find.text('Bookworm').hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('badges page through unclaimed, in-progress, claimed, locked',
      (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(
      _harness([
        _achievement(id: 'locked', titleEn: 'Locked', progress: 0),
        _achievement(
          id: 'claimed',
          titleEn: 'Claimed',
          progress: 20,
          isUnlocked: true,
          isClaimed: true,
          reward: const AchievementReward(seeds: 20, bananas: 0),
        ),
        _achievement(id: 'going', titleEn: 'Going', progress: 10),
        _achievement(
          id: 'unclaimed',
          titleEn: 'Unclaimed',
          progress: 20,
          isUnlocked: true,
          reward: const AchievementReward(seeds: 20, bananas: 0),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    final order = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .whereType<String>()
        .where(
          (t) => const {
            'Unclaimed',
            'Going',
            'Claimed',
            'Locked',
          }.contains(t),
        )
        .toList();

    expect(order, ['Unclaimed', 'Going', 'Claimed', 'Locked']);
  });

  testWidgets('earned, started and untouched badges read as three states',
      (tester) async {
    Future<double> opacityOf(Achievement achievement) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: AchievementBadge(achievement: achievement)),
          ),
        ),
      );
      return tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byType(AchievementBadge),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
    }

    final earned = await opacityOf(
      _achievement(id: 'a', titleEn: 'A', progress: 20, isUnlocked: true),
    );
    final started = await opacityOf(
      _achievement(id: 'b', titleEn: 'B', progress: 10),
    );
    final untouched = await opacityOf(
      _achievement(id: 'c', titleEn: 'C', progress: 0),
    );

    expect(earned, 1.0);
    expect(started, lessThan(earned));
    expect(
      started,
      greaterThan(untouched),
      reason: 'a started badge should recede from earned without going grey',
    );
  });

  testWidgets('badge effects finish inside the badge box', (tester) async {
    const size = AchievementTileMetrics.badgeSize;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AchievementBadge(
              achievement: _achievement(
                id: 'epic',
                titleEn: 'Epic',
                progress: 20,
                isUnlocked: true,
                rarity: AchievementRarity.epic,
              ),
              size: size,
            ),
          ),
        ),
      ),
    );

    // A rare badge used to sit in a coloured halo. It reads as a shadow next to
    // the artwork, so nothing behind the hexagon should be casting one now.
    final haloes = tester.widgetList<Container>(find.byType(Container)).where((
      c,
    ) {
      final decoration = c.decoration;
      return decoration is BoxDecoration &&
          (decoration.boxShadow?.isNotEmpty ?? false);
    });
    expect(haloes, isEmpty, reason: 'halo');

    // Anything reaching past the box gets clipped by the host scroll view,
    // which is what left effects with flat edges.
    const shape = AchievementTileMetrics.badgeShapeSize;

    // The hexagon's drop shadow is offset downwards then blurred, so its bottom
    // is the furthest reach; a Gaussian is spent by three sigma.
    final shadowReach = shape / 2 + shape * 0.026 + 3 * (shape * 0.043);
    expect(shadowReach, lessThanOrEqualTo(size / 2), reason: 'drop shadow');
  });

  testWidgets('in-progress badges use the count below instead of a ring', (
    tester,
  ) async {
    const size = AchievementTileMetrics.badgeSize;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AchievementBadge(
              achievement: _achievement(
                id: 'started',
                titleEn: 'Started',
                progress: 10,
                target: 20,
              ),
              size: size,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('achievements grid keeps long names readable at a large font',
      (tester) async {
    _usePhoneViewport(tester);
    _useLargeSystemFont(tester);
    await tester.pumpWidget(await _screenHarness(_items));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    _expectTitlesFit(tester, ['Conversation Master', 'Banana Graduate']);

    // Dropping to three columns is what buys the labels that extra width.
    final grid = tester.widget<GridView>(find.byType(GridView).first);
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 3);
  });
}
