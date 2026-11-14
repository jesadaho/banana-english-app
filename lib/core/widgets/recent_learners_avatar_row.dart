import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/entities.dart';
import '../../features/settings/domain/default_avatars.dart';
import '../theme/app_spacing.dart';
import 'overlapping_avatar_stack.dart';

/// Intro social proof — hides itself while loading.
///
/// With fewer than two recent learners (or on error) the row is topped up
/// with Bogy/Nana to a random 1–3 learners, chosen once per screen.
class RecentLearnersAvatarRow extends StatefulWidget {
  const RecentLearnersAvatarRow({
    super.key,
    required this.async,
  });

  final AsyncValue<LessonRecentLearners> async;

  @override
  State<RecentLearnersAvatarRow> createState() =>
      _RecentLearnersAvatarRowState();
}

class _RecentLearnersAvatarRowState extends State<RecentLearnersAvatarRow> {
  static const _minRealLearners = 2;
  static const _maxFiller = 3;

  final _random = Random();
  late final int _fillTarget = 1 + _random.nextInt(_maxFiller);
  late final List<String> _fillerPool = [
    DefaultAvatars.defaultId,
    'nana',
  ]..shuffle(_random);

  /// Only Bogy and Nana are used as filler faces; a third filler learner
  /// shows up as the stack's "+N" count instead of a repeated face.
  LessonRecentLearners _withFiller(LessonRecentLearners learners) {
    if (learners.total >= _minRealLearners) return learners;
    final ids = [...learners.avatarIds];
    for (final id in _fillerPool) {
      if (ids.length >= _fillTarget) break;
      if (!ids.contains(id)) ids.add(id);
    }
    final total = max(learners.total, max(ids.length, _fillTarget));
    return LessonRecentLearners(total: total, avatarIds: ids);
  }

  @override
  Widget build(BuildContext context) {
    final learners = widget.async.when<LessonRecentLearners?>(
      data: _withFiller,
      loading: () => null,
      error: (_, __) =>
          _withFiller(const LessonRecentLearners(total: 0, avatarIds: [])),
    );
    if (learners == null || learners.avatarIds.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Center(
        child: OverlappingAvatarStack(
          avatarIds: learners.avatarIds,
          total: learners.total,
        ),
      ),
    );
  }
}
