import '../../core/config/api_config.dart';
import '../../core/services/feature_flags_remote_config.dart';
import '../../domain/entities/entities.dart';

bool liveTalkVisible(FeatureFlags? flags) => flags?.liveTalkEnabled == true;

bool liveTalkCanCreate(
  UserProfile? profile, {
  ApiEnvironment? environment,
}) {
  if (profile?.liveTalkCanCreate == true) return true;
  final level = profile?.liveTalkHostLevel;
  if (level == 'host' || level == 'official') return true;
  final env = environment ?? ApiEnvironment.fromUrl(ApiConfig.baseUrl);
  return env == ApiEnvironment.staging || env == ApiEnvironment.local;
}

bool liveTalkCanSpeak(String? band, String minSpeakLevel) {
  const rank = {
    'Seed': 0,
    'Seed+': 1,
    'Seed++': 2,
    'A1': 3,
    'A1+': 4,
    'A2': 5,
    'B1': 6,
  };
  if (minSpeakLevel == 'listen_all') return true;
  final value = rank[band];
  if (value == null) return false;
  if (minSpeakLevel == 'a2') return value >= 5;
  return value >= 3;
}
