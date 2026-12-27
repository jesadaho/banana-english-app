import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'onboarding_version.dart';

/// Answers collected during onboarding v2.
///
/// The display name is kept here (not in prefs) until the last step:
/// `isOnboardingCompleted` treats a saved display name as "onboarded", so
/// saving it early would bounce the user out of the flow.
class OnboardingV2State {
  const OnboardingV2State({
    this.displayName = '',
    this.gender,
    this.ageRange,
    this.acquisitionSource,
    this.tookPlacement = false,
    this.placementLevel,
    this.placementCorrect,
    this.placementTotal,
    this.placementPayload,
    this.preview = false,
    this.beach = false,
    this.avatarId,
  });

  /// Character picked on the name screen. When set, the gender answer no
  /// longer seeds Bogy / Nana over it.
  final String? avatarId;

  final String displayName;
  final String? gender;
  final String? ageRange;
  final String? acquisitionSource;
  final bool tookPlacement;

  /// CEFR-style label from the placement interview, e.g. `A1`, `A2`.
  final String? placementLevel;
  final int? placementCorrect;
  final int? placementTotal;
  final Map<String, dynamic>? placementPayload;

  /// Debug preview from Settings: walk the screens without saving anything
  /// to the account (user is already onboarded).
  final bool preview;

  /// [OnboardingVersion.v3]: the pages lead to Teacher Bee on the beach.
  final bool beach;

  /// For analytics.
  OnboardingVersion get version =>
      beach ? OnboardingVersion.v3 : OnboardingVersion.v2;

  OnboardingV2State copyWith({
    String? displayName,
    String? gender,
    String? ageRange,
    String? acquisitionSource,
    bool? tookPlacement,
    String? placementLevel,
    int? placementCorrect,
    int? placementTotal,
    Map<String, dynamic>? placementPayload,
    String? avatarId,
  }) {
    return OnboardingV2State(
      displayName: displayName ?? this.displayName,
      gender: gender ?? this.gender,
      ageRange: ageRange ?? this.ageRange,
      acquisitionSource: acquisitionSource ?? this.acquisitionSource,
      tookPlacement: tookPlacement ?? this.tookPlacement,
      placementLevel: placementLevel ?? this.placementLevel,
      placementCorrect: placementCorrect ?? this.placementCorrect,
      placementTotal: placementTotal ?? this.placementTotal,
      placementPayload: placementPayload ?? this.placementPayload,
      preview: preview,
      beach: beach,
      avatarId: avatarId ?? this.avatarId,
    );
  }
}

class OnboardingV2Notifier extends StateNotifier<OnboardingV2State> {
  OnboardingV2Notifier() : super(const OnboardingV2State());

  void setName(String name) =>
      state = state.copyWith(displayName: name.trim());

  void setAvatar(String avatarId) =>
      state = state.copyWith(avatarId: avatarId);

  void setAboutYou({String? gender, String? ageRange}) =>
      state = state.copyWith(gender: gender, ageRange: ageRange);

  void setSource(String source) =>
      state = state.copyWith(acquisitionSource: source);

  void setPlacementResult(
    String level, {
    int? correct,
    int? total,
    Map<String, dynamic>? payload,
  }) =>
      state = state.copyWith(
        tookPlacement: true,
        placementLevel: level,
        placementCorrect: correct,
        placementTotal: total,
        placementPayload: payload,
      );

  /// The test was left with too little to tell a level from.
  void clearPlacementResult() => state = OnboardingV2State(
        displayName: state.displayName,
        gender: state.gender,
        ageRange: state.ageRange,
        acquisitionSource: state.acquisitionSource,
        avatarId: state.avatarId,
        preview: state.preview,
        beach: state.beach,
      );

  void mergePlacementTurnDebug({
    List<int?>? progressScores,
    Map<String, dynamic>? lastRow,
    Map<String, dynamic>? payload,
  }) {
    if (payload != null) {
      state = state.copyWith(tookPlacement: true, placementPayload: payload);
      return;
    }
    final current = Map<String, dynamic>.from(state.placementPayload ?? {});
    if (progressScores != null) {
      current['progressScores'] = progressScores;
    }
    if (lastRow != null) {
      final rows = [
        for (final row in (current['questionResults'] as List? ?? const []))
          if (row is Map) Map<String, dynamic>.from(row),
      ];
      final id = '${lastRow['questionId'] ?? ''}';
      final index = rows.indexWhere((row) => '${row['questionId']}' == id);
      if (index >= 0) {
        rows[index] = lastRow;
      } else {
        rows.add(lastRow);
      }
      current['questionResults'] = rows;
    }
    if (current.isEmpty) return;
    state = state.copyWith(placementPayload: current);
  }

  void reset({bool beach = false}) =>
      state = OnboardingV2State(beach: beach);

  void startPreview({bool beach = false}) =>
      state = OnboardingV2State(preview: true, beach: beach);
}

final onboardingV2Provider =
    StateNotifierProvider<OnboardingV2Notifier, OnboardingV2State>(
  (ref) => OnboardingV2Notifier(),
);
