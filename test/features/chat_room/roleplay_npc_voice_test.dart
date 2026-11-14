import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/chat_room/domain/roleplay_npc_avatars.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const intro = RoleplayIntroPrompt(
    subtitle: 'คุณกำลังคุยกับบาริสต้า',
    npcEmoji: '🧔',
    npcLabel: 'บาริสต้า',
    npcName: 'Barista',
  );
  const barista = RoleplayNpcPrompt(emoji: '🧔', name: 'Barista');

  test('Start Roleplay intro still uses Teacher B voice', () {
    expect(
      RoleplayNpcAvatars.usesNpcVoice(
        roleplayIntro: intro,
        roleplayNpc: barista,
      ),
      isFalse,
    );
  });

  test('active roleplay uses the NPC voice', () {
    expect(
      RoleplayNpcAvatars.usesNpcVoice(
        roleplayIntro: null,
        roleplayNpc: barista,
      ),
      isTrue,
    );
  });

  test('teaching turns stay on Teacher B', () {
    expect(
      RoleplayNpcAvatars.usesNpcVoice(
        roleplayIntro: null,
        roleplayNpc: null,
      ),
      isFalse,
    );
  });
}
