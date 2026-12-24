import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/tile_data_provider.dart';
import '../../../core/srs/srs_item.dart';
import '../../../core/srs/srs_provider.dart';
import '../../../shared/models/tile_model.dart';

final _tilesByIdProvider = Provider<Map<String, TileModel>>((ref) {
  final tiles = ref.watch(tileDataProvider).valueOrNull ?? const <TileModel>[];
  return {for (final tile in tiles) tile.id: tile};
});

typedef DueReview = (SrsItem, TileModel?);

final graveyardDueProvider = Provider.autoDispose<List<DueReview>>((ref) {
  final due = ref.watch(dueItemsProvider);
  final tiles = ref.watch(_tilesByIdProvider);
  return [
    for (final item in due)
      (item, item.type == 'flashcard' ? tiles[item.itemId] : null),
  ];
});

/// 汇总所有闪卡作答，而非逐牌百分比的平均值。无样本的花色不参与排名。
final suitErrorRatesProvider = Provider<Map<String, double>>((ref) {
  final items = ref.watch(srsItemsProvider);
  final tiles = ref.watch(_tilesByIdProvider);
  final totals = <String, int>{};
  final mistakes = <String, int>{};
  for (final item in items.values) {
    if (item.type != 'flashcard' || item.gradedAttempts == 0) continue;
    final suit = tiles[item.itemId]?.suit.name;
    if (suit == null) continue;
    totals[suit] = (totals[suit] ?? 0) + item.gradedAttempts;
    mistakes[suit] = (mistakes[suit] ?? 0) + item.gradedMistakes;
  }
  return {
    for (final entry in totals.entries)
      entry.key: mistakes[entry.key]! / entry.value,
  };
});
