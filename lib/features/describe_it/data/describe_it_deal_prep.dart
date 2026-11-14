import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/describe_it_item.dart';

/// Random card order per play. The hinted card stays first because its hint
/// teaches the answer pattern for the rest of the pack.
List<DescribeItItem> shuffleDescribeItDeal(
  List<DescribeItItem> items, {
  Random? random,
}) {
  final hintedIndex = items.indexWhere((item) => item.hasHint);
  final hinted = hintedIndex >= 0 ? items[hintedIndex] : null;
  final rest = [
    for (var i = 0; i < items.length; i++)
      if (i != hintedIndex) items[i],
  ]..shuffle(random);
  return [if (hinted != null) hinted, ...rest];
}

/// Deal shuffled and image-warmed on the intro; the play screen takes it once
/// so every new play reshuffles.
final describeItPreparedDealProvider =
    StateProvider.family<List<DescribeItItem>?, String>((ref, poolId) => null);
