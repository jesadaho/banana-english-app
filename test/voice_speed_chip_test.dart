import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/features/chat_room/presentation/widgets/chat_scene_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lesson speed chip only speeds up and wraps back to 1x', () {
    expect(VoiceSpeed.normal.nextLessonChipSpeed, VoiceSpeed.quick);
    expect(VoiceSpeed.quick.nextLessonChipSpeed, VoiceSpeed.fast);
    expect(VoiceSpeed.fast.nextLessonChipSpeed, VoiceSpeed.normal);
    expect(VoiceSpeed.slow.nextLessonChipSpeed, VoiceSpeed.normal);
  });

  test('saved speed applies in a lesson and stays normal outside', () {
    expect(
      speechSpeedForPlayback(lessonActive: true, selected: VoiceSpeed.fast),
      VoiceSpeed.fast,
    );
    expect(
      speechSpeedForPlayback(lessonActive: false, selected: VoiceSpeed.fast),
      VoiceSpeed.normal,
    );
  });

  test('1.25x sits between normal and fast', () {
    expect(VoiceSpeed.quick.playbackRate, 1.25);
    expect(VoiceSpeed.quick.chipLabel, '1.25x');
    expect(VoiceSpeed.quick.deviceSpeechRate,
        inExclusiveRange(VoiceSpeed.normal.deviceSpeechRate, VoiceSpeed.fast.deviceSpeechRate));
  });

  for (final v2 in [false, true]) {
    testWidgets('header shows a tappable speed chip (v2: $v2)', (tester) async {
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ChatSceneHeader(
            missionTitle: 'Greetings',
            v2: v2,
            onEndSession: () {},
            speedLabel: '1.25x',
            onSpeedTap: () => taps++,
          ),
        ),
      ));
      await tester.tap(find.text('1.25x'));
      expect(taps, 1);
    });
  }
}
