import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/journey/presentation/journey_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Series> _fixtureSeries() => [
      const Series(
        seriesId: 'everyday_english',
        titleEn: 'Everyday English',
        titleTh: 'ทุกวัน',
        subtitleTh: '',
        order: 0,
        coverImage: 'category_daily_life',
        isUnlocked: true,
        isCompleted: true,
        completedMissions: 3,
        totalMissions: 3,
        currentSimulationId: null,
        missions: [],
      ),
      const Series(
        seriesId: 'travel_essentials',
        titleEn: 'Travel Essentials',
        titleTh: 'ท่องเที่ยว',
        subtitleTh: '',
        order: 1,
        coverImage: 'category_travel',
        isUnlocked: true,
        isCompleted: false,
        completedMissions: 1,
        totalMissions: 3,
        currentSimulationId: 'hotel_checkin_easy',
        missions: [],
      ),
      const Series(
        seriesId: 'business_basics',
        titleEn: 'Business Basics',
        titleTh: 'งาน',
        subtitleTh: '',
        order: 2,
        coverImage: 'category_business',
        isUnlocked: false,
        isCompleted: false,
        completedMissions: 0,
        totalMissions: 3,
        currentSimulationId: null,
        missions: [],
      ),
      const Series(
        seriesId: 'survival_english',
        titleEn: 'Survival English',
        titleTh: 'เอาตัวรอด',
        subtitleTh: '',
        order: 3,
        coverImage: 'category_survival',
        isUnlocked: false,
        isCompleted: false,
        completedMissions: 0,
        totalMissions: 3,
        currentSimulationId: null,
        missions: [],
      ),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'xp_balance': 3280,
      'banana_balance': 2,
      'banana_seed_balance': 105,
      'user_display_name': 'เพื่อน',
    });
  });

  testWidgets('Journey screen shows profile, currencies, and chapter states',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          seriesProvider.overrideWith((ref) async => _fixtureSeries()),
          streakProvider.overrideWith((ref) async => 15),
          recentActivityProvider.overrideWith((ref) async => const []),
          userProfileProvider.overrideWith(
            (ref) async => const UserProfile(
              displayName: 'เพื่อน',
              bananaBalance: 2,
              xpBalance: 3280,
              bananaSeedBalance: 105,
              streakDays: 15,
              dailyUsedToday: false,
              onboardingCompleted: true,
            ),
          ),
        ],
        child: const MaterialApp(home: JourneyScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Journey'), findsOneWidget);
    expect(find.text('Your Chapters'), findsOneWidget);
    expect(find.text('Recent Activity'), findsOneWidget);
    expect(find.text('Level 3'), findsOneWidget);
    expect(find.textContaining('1,280'), findsWidgets);
    expect(find.textContaining('720 XP'), findsOneWidget);
    expect(find.text('105'), findsWidgets);
    expect(find.text('Gems'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('Current Streak'), findsOneWidget);

    expect(find.text('Everyday English'), findsOneWidget);
    expect(find.text('Travel Essentials'), findsOneWidget);
    expect(find.text('Business Basics'), findsOneWidget);
    expect(find.text('Survival English'), findsOneWidget);

    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('In Progress'), findsOneWidget);
    expect(find.text('Locked'), findsNWidgets(2));
  });
}
