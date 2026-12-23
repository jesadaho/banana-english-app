import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/features/minigames/domain/minigame_play_intro.dart';
import 'package:banana_english/features/ui_v2/domain/ui_v2_lesson_stats.dart';
import 'package:banana_english/features/ui_v2/presentation/flutter_celebration/flutter_celebration_film.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_celebration.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_game_intro.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_lesson_result.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_mic_permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> phone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('v2 mic screen asks for permission and can open settings',
      (tester) async {
    await phone(tester);
    var allowed = false;
    var openedSettings = false;
    await tester.pumpWidget(
      MaterialApp(
        home: UiV2MicPermissionBody(
          locale: ContentLocale.th,
          permanentlyDenied: false,
          checking: false,
          onBack: () {},
          onAllow: () => allowed = true,
          onOpenSettings: () => openedSettings = true,
        ),
      ),
    );

    expect(find.text('เปิดไมค์เพื่อฝึกพูดกับครูบี'), findsOneWidget);
    final allow = tester.getRect(find.text('อนุญาตไมค์'));
    final back = tester.getRect(find.text('ย้อนกลับ'));
    expect(back.top - allow.bottom, greaterThan(8));
    expect(back.top - allow.bottom, lessThan(36));
    await tester.tap(find.text('อนุญาตไมค์'));
    expect(allowed, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: UiV2MicPermissionBody(
          locale: ContentLocale.th,
          permanentlyDenied: true,
          checking: false,
          onBack: () {},
          onAllow: () {},
          onOpenSettings: () => openedSettings = true,
        ),
      ),
    );
    expect(find.text('ไมค์ถูกปิดอยู่ เปิดได้ที่การตั้งค่าของเครื่อง'),
        findsOneWidget);
    await tester.tap(find.text('ไปตั้งค่า'));
    expect(openedSettings, isTrue);
  });

  testWidgets('v2 celebration continue works once the panel is in',
      (tester) async {
    await phone(tester);
    var continued = false;
    await tester.pumpWidget(
      MaterialApp(
        home: UiV2Celebration(
          locale: ContentLocale.th,
          level: UiV2CelebrationLevel.perfect,
          rewardsSettled: true,
          onContinue: () => continued = true,
        ),
      ),
    );
    final film = tester.widget<FlutterCelebrationFilm>(
      find.byType(FlutterCelebrationFilm),
    );
    expect(film.level, UiV2CelebrationLevel.perfect);
    expect(find.text('Perfect!'), findsNothing);
    expect(find.text('บทเรียนสำเร็จ!'), findsOneWidget);
    // The word and the panel wait for the film (the moon lands last).
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Perfect!'), findsOneWidget);
    await tester.tap(find.text('ไปต่อ'));
    expect(continued, isTrue);
  });

  testWidgets('v2 result shows spoken turns, accuracy, and time',
      (tester) async {
    await phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: UiV2LessonResultBody(
          locale: ContentLocale.th,
          lessonTitle: 'Greetings',
          stats: const UiV2LessonStats(
            lessonId: 'greetings',
            spokenTurns: 8,
            elapsedSec: 252,
            accuracyPercent: 90,
          ),
          hasNext: true,
          leaving: false,
          onReplay: () {},
          onContinue: () {},
          onHome: () {},
        ),
      ),
    );
    expect(find.text('ฝึกพูดสำเร็จ!'), findsOneWidget);
    expect(find.text('คุณลองพูด'), findsOneWidget);
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('4:12'), findsOneWidget);
    expect(find.text('เรียนอีกครั้ง'), findsOneWidget);
    expect(find.text('ไปต่อ'), findsOneWidget);
    expect(find.text('กลับหน้าหลัก'), findsNothing); // only Next now
    expect(find.text('ลองภารกิจ Meet Max'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('v2 result fits a short English phone without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: UiV2LessonResultBody(
          locale: ContentLocale.en,
          lessonTitle: 'Greetings',
          stats: const UiV2LessonStats(
            lessonId: 'greetings',
            spokenTurns: 4,
            elapsedSec: 96,
            accuracyPercent: 80,
          ),
          hasNext: true,
          leaving: false,
          onReplay: () {},
          onContinue: () {},
          onHome: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Speaking practice done!'), findsOneWidget);
    expect(find.text('You tried speaking'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('1:36'), findsOneWidget);
  });

  testWidgets('v2 game intro shows Say It card layout', (tester) async {
    await phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: UiV2GameIntroBody(
          locale: ContentLocale.th,
          spec: MinigamePlayIntroSpec.resolve(
            kind: MinigamePlayKind.sayIt,
            itemId: 'fnd_v2_first_conversation',
            fromFoundation: true,
          ),
          code: '1.3',
          balance: 12,
          playLabel: 'เริ่มเล่น',
          canPlay: true,
          onBack: () {},
          onPlay: () {},
        ),
      ),
    );
    expect(find.text('Practice 1.3'), findsOneWidget);
    expect(find.text('Say It in English'), findsOneWidget);
    expect(find.text('เริ่มเล่น'), findsOneWidget);
  });

  testWidgets('v2 game intros show the new cover art', (tester) async {
    await phone(tester);
    Future<void> pump(
        MinigamePlayKind kind, String itemId, String asset) async {
      await tester.pumpWidget(
        MaterialApp(
          home: UiV2GameIntroBody(
            locale: ContentLocale.th,
            spec: MinigamePlayIntroSpec.resolve(
              kind: kind,
              itemId: itemId,
              fromFoundation: true,
            ),
            code: '1.3',
            balance: 12,
            playLabel: 'เริ่มเล่น',
            canPlay: true,
            onBack: () {},
            onPlay: () {},
          ),
        ),
      );
      expect(find.image(AssetImage(asset)), findsOneWidget);
    }

    await pump(
      MinigamePlayKind.emojiSpeak,
      'ee_about_me',
      'assets/images/emoji_speak/intro_art.jpg',
    );
    await pump(
      MinigamePlayKind.describeIt,
      'see_and_say',
      'assets/images/describe_it/intro_art.jpg',
    );
    await pump(
      MinigamePlayKind.listenUp,
      'listen_up',
      'assets/images/listen_up/intro_art.jpg',
    );
    await pump(
      MinigamePlayKind.listenDrill,
      'listen_drill',
      'assets/images/listen_up/intro_art.jpg',
    );
  });
}
