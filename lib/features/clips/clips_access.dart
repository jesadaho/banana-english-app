import '../../core/config/api_config.dart';
import '../../core/services/feature_flags_remote_config.dart';
import '../../domain/entities/entities.dart';
import 'domain/clip_models.dart';

/// Clips tab: Remote Config `clips_enabled`, always on for staging / local.
bool clipsVisible(FeatureFlags? flags, {ApiEnvironment? environment}) {
  if (flags?.clipsEnabled == true) return true;
  final env = environment ?? ApiEnvironment.fromUrl(ApiConfig.baseUrl);
  return env == ApiEnvironment.staging || env == ApiEnvironment.local;
}

abstract final class ClipRoutes {
  static const tab = '/clips';
  static String clip(String id, {String mode = 'watch'}) => '/clips/$id?mode=$mode';
}

/// Banana Original clips are Pro: a free user gets the PRO badge and the
/// plans page instead of the player.
bool clipNeedsPro(ClipCard clip, SubscriptionTier tier) =>
    clip.isBananaOriginal && tier == SubscriptionTier.free;
