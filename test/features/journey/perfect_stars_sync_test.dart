import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/data/mock/mock_repositories.dart';
import 'package:banana_english/features/journey/domain/perfect_minigame_stars.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingUserRepository extends MockUserRepository {
  _RecordingUserRepository(super.prefs);

  final uploads = <Set<String>>[];

  @override
  Future<Set<String>> addPerfectStars(Iterable<String> keys) {
    uploads.add(keys.toSet());
    return super.addPerfectStars(keys);
  }
}

void main() {
  test('uploads local-only stars and counts the union once', () async {
    SharedPreferences.setMockInitialValues({
      'mock_server_perfect_stars': ['say_it:topic_b', 'listen_up:pool_c'],
    });
    final prefs = await SharedPreferences.getInstance();
    final repo = _RecordingUserRepository(prefs);
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      userRepositoryProvider.overrideWithValue(repo),
      localPerfectStarKeysProvider
          .overrideWithValue({'emoji_speak:pool_a', 'say_it:topic_b'}),
    ]);
    addTearDown(container.dispose);

    container.read(serverPerfectStarsProvider);
    await container.read(serverPerfectStarsProvider.notifier).syncNow();

    expect(repo.uploads, [
      {'emoji_speak:pool_a'},
    ]);
    expect(container.read(serverPerfectStarsProvider), {
      'emoji_speak:pool_a',
      'say_it:topic_b',
      'listen_up:pool_c',
    });
    expect(container.read(perfectMinigameStarsProvider), 3);
  });
}
