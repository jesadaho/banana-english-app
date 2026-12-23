import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/api_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../learn/domain/foundation_path.dart';

enum UiVersion { v1, v2 }

extension UiVersionStorage on UiVersion {
  String get storageKey => name;

  static UiVersion fromStorage(String? value) {
    if (value == UiVersion.v2.name) return UiVersion.v2;
    return UiVersion.v1;
  }
}

ApiEnvironment readApiEnvironmentForUi(SharedPreferences prefs) {
  final stored = ApiEnvironment.tryParse(
    prefs.getString(AppConstants.apiEnvironmentKey),
  );
  return stored ?? ApiEnvironment.fromUrl(ApiConfig.compileTimeBaseUrl);
}

/// Path lessons and games default to v2 until the learner picks v1 in Settings.
UiVersion defaultUiVersionFor(ApiEnvironment _) => UiVersion.v2;

UiVersion readUiVersion(
  SharedPreferences prefs, {
  ApiEnvironment? environment,
}) {
  final stored = prefs.getString(AppConstants.uiVersionKey);
  if (stored == UiVersion.v2.name) return UiVersion.v2;
  if (stored == UiVersion.v1.name) return UiVersion.v1;
  return defaultUiVersionFor(environment ?? readApiEnvironmentForUi(prefs));
}

final uiVersionProvider =
    StateNotifierProvider<UiVersionNotifier, UiVersion>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final environment = ref.watch(apiEnvironmentProvider);
  return UiVersionNotifier(
    prefs,
    readUiVersion(prefs, environment: environment),
  );
});

class UiVersionNotifier extends StateNotifier<UiVersion> {
  UiVersionNotifier(this._prefs, UiVersion initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setVersion(UiVersion version) async {
    await _prefs.setString(AppConstants.uiVersionKey, version.storageKey);
    state = version;
  }
}

/// Chapter 1–2 content ids, used when the Foundation path is not loaded yet.
const uiV2FallbackLessonIds = {
  'greetings',
  'introductions',
  'yes_no_maybe',
  'fnd_v7_please_and_thank_you',
  'fnd_v7_goodbye_see_you',
  'v7_u01n01',
  'v7_u01n02',
  'v7_u01n04',
  'v7_u02n01',
  'v7_u02n03',
};

const uiV2FallbackSayItIds = {
  'fnd_v2_first_conversation',
  'fnd_v7_u02n02',
  'fnd_v7_u02n05',
  'v7_u01n03',
};

const uiV2FallbackNewWordsIds = {
  'new_words_praise',
  'v7_u02n06',
};

bool _isFoundationPath(FoundationPath path) => path.pathId != 'adventure_a2';

FoundationPathChapter? _chapterForContent(
    FoundationPath path, String contentId) {
  final node = path.nodeByContentId(contentId);
  if (node == null) return null;
  return path.chapterForNode(node.id);
}

bool _chapterUsesUiV2(FoundationPathChapter? chapter) =>
    chapter != null && !chapter.isFinale && chapter.number >= 1;

/// True when the learner is on v2 and [contentId] is a Foundation path node.
bool uiV2AppliesToContent({
  required UiVersion version,
  required String contentId,
  FoundationPath? path,
}) {
  if (version != UiVersion.v2) return false;
  final resolved = path ?? activeLearnPathFor(contentId);
  if (resolved != null && _isFoundationPath(resolved)) {
    final node = resolved.nodeByContentId(contentId);
    if (node != null) {
      return _chapterUsesUiV2(_chapterForContent(resolved, contentId));
    }
  }
  return uiV2FallbackLessonIds.contains(contentId) ||
      uiV2FallbackSayItIds.contains(contentId) ||
      uiV2FallbackNewWordsIds.contains(contentId);
}

bool uiV2LessonApplies({
  required UiVersion version,
  required String lessonId,
  FoundationPath? path,
}) {
  if (version != UiVersion.v2) return false;
  final resolved = path ?? activeLearnPathFor(lessonId);
  if (resolved != null) {
    final node = resolved.nodeByContentId(lessonId);
    if (node != null) {
      final pronunciation = node.type == FoundationNodeType.pronunciation;
      if (node.type != FoundationNodeType.lesson && !pronunciation) {
        return false;
      }
      if (!pronunciation && !_isFoundationPath(resolved)) return false;
      return _chapterUsesUiV2(_chapterForContent(resolved, lessonId));
    }
  }
  return uiV2FallbackLessonIds.contains(lessonId);
}

bool uiV2GameIntroApplies({
  required UiVersion version,
  required String itemId,
  required FoundationNodeType kind,
  FoundationPath? path,
}) {
  if (version != UiVersion.v2) return false;
  if (!_uiV2GameKind(kind)) return false;
  final resolved = path ?? activeLearnPathFor(itemId);
  if (resolved != null) {
    final node = resolved.nodeByContentId(itemId);
    if (node != null) {
      if (node.type != kind) return false;
      return _chapterUsesUiV2(_chapterForContent(resolved, itemId));
    }
  }
  if (kind == FoundationNodeType.sayIt) {
    return uiV2FallbackSayItIds.contains(itemId);
  }
  if (kind == FoundationNodeType.newWords) {
    return uiV2FallbackNewWordsIds.contains(itemId);
  }
  return false;
}

bool _uiV2GameKind(FoundationNodeType kind) =>
    kind == FoundationNodeType.sayIt ||
    kind == FoundationNodeType.newWords ||
    kind == FoundationNodeType.emojiSpeak ||
    kind == FoundationNodeType.describeIt ||
    kind == FoundationNodeType.listenUp ||
    kind == FoundationNodeType.listenDrill ||
    kind == FoundationNodeType.storyBites;

/// Path that owns [contentId]. Foundation wins when both maps contain it.
FoundationPath? uiV2OwningPath(
  String contentId, {
  FoundationPath? foundation,
  FoundationPath? adventure,
}) {
  if (foundation?.nodeByContentId(contentId) != null) return foundation;
  if (adventure?.nodeByContentId(contentId) != null) return adventure;
  return foundation ?? adventure;
}

String? lessonIdFromMicNextRoute(String nextRoute) {
  final uri = Uri.tryParse(nextRoute);
  final path = uri?.path ?? nextRoute;
  const prefix = '/chat/lesson/';
  if (!path.startsWith(prefix)) return null;
  final id = path.substring(prefix.length);
  if (id.isEmpty) return null;
  return id;
}

const uiV2LessonCoverAsset = 'assets/images/ui_v2/lesson-default.webp';

int uiV2ChapterNumberFor(String contentId, {FoundationPath? path}) {
  final resolved = path ?? activeLearnPathFor(contentId);
  if (resolved != null) {
    final chapter = _chapterForContent(resolved, contentId);
    if (chapter != null) return chapter.number;
  }
  if (contentId.contains('u02') ||
      contentId == 'fnd_v7_please_and_thank_you' ||
      contentId == 'fnd_v7_goodbye_see_you' ||
      contentId == 'new_words_praise' ||
      contentId == 'fnd_v7_u02n02' ||
      contentId == 'fnd_v7_u02n05') {
    return 2;
  }
  return 1;
}
