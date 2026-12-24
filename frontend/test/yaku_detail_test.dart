import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilezhan/features/hand_analyzer/domain/hand_analyzer.dart';
import 'package:tilezhan/features/yaku_detail/presentation/yaku_labels.dart';
import 'package:tilezhan/shared/engine/shanten_calculator.dart';
import 'package:tilezhan/l10n/generated/app_localizations.dart';
import 'package:tilezhan/features/yaku_detail/domain/yaku_data.dart';
import 'package:tilezhan/features/yaku_detail/presentation/yaku_detail_screen.dart';

void main() {
  group('YakuData', () {
    test('all yaku have valid data', () {
      expect(allYaku.length, greaterThanOrEqualTo(12));
      for (final y in allYaku) {
        expect(y.id, isNotEmpty);
        expect(y.nameEn, isNotEmpty);
        expect(y.closedHan, greaterThan(0));
        if (y.openHan != null) {
          expect(y.openHan, greaterThan(0));
        }
        expect(y.exampleTiles, isNotEmpty);
      }
    });

    test('39 种役均有三语规则和提示，34 组听牌与引擎给出的进张一致', () {
      var canAnalyze = 0;
      for (final yaku in allYaku) {
        for (final locale in AppLocalizations.supportedLocales) {
          final l10n = lookupAppLocalizations(locale);
          final copy = yaku.guidance(l10n);
          expect(copy.rule, isNot(l10n.commonNotFound), reason: yaku.id);
          expect(copy.tip, isNotEmpty, reason: yaku.id);
        }
        final tiles = yaku.exampleTiles;
        final win = yaku.winningTile;
        final fullHand = [...tiles, if (win != null) win];
        for (final id in fullHand.toSet()) {
          expect(id, matches(RegExp(r'^(?:[mps][1-9]|z[1-7])$')),
              reason: yaku.id);
          expect(fullHand.where((t) => t == id).length, lessThanOrEqualTo(4),
              reason: yaku.id);
        }
        if (win == null) continue;
        canAnalyze++;
        expect(tiles, hasLength(13), reason: yaku.id);
        final analysis = HandAnalyzer.analyze(tiles) as DrawHandAnalysis;
        expect(analysis.minimumShanten, 0, reason: yaku.id);
        expect(analysis.effectiveTileIds, contains(win), reason: yaku.id);
        expect(ShantenCalculator.fromIds(fullHand).calculate(), -1,
            reason: yaku.id);
      }
      expect(canAnalyze, 34);
    });

    test('特殊役牌数与互斥组合不混用', () {
      expect(getYakuById('rinshan_kaihou')!.exampleTiles, hasLength(15));
      expect(getYakuById('san_kantsu')!.exampleTiles, hasLength(17));
      expect(getYakuById('suu_kantsu')!.exampleTiles, hasLength(18));
      expect(getYakuById('tenhou')!.exampleTiles, hasLength(14));
      expect(getYakuById('nagashi_mangan')!.winningTile, isNull);
      expect(getYakuById('shousangen')!.combos.single.totalHan, 4);
      for (final (a, b) in [
        ('shousangen', 'daisangen'),
        ('chanta', 'junchan'),
        ('honitsu', 'chinitsu'),
        ('junchan', 'honitsu'),
        ('honroutou', 'chanta'),
        ('ryanpeikou', 'chitoitsu'),
      ]) {
        expect(getYakuById(a)!.partners.expand((p) => p), isNot(contains(b)));
        expect(getYakuById(b)!.partners.expand((p) => p), isNot(contains(a)));
      }
    });

    test('all yaku IDs are unique', () {
      final ids = allYaku.map((y) => y.id).toSet();
      expect(ids.length, allYaku.length);
    });

    test('han values are realistic and open hands never gain han', () {
      for (final y in allYaku) {
        expect(y.closedHan, inInclusiveRange(1, 26));
        if (y.openHan != null) {
          expect(y.openHan, inInclusiveRange(1, y.closedHan));
        }
      }
    });

    test('open-hand reductions have exact closed and open values', () {
      const expected = <String, (int, int)>{
        'chanta': (2, 1),
        'honitsu': (3, 2),
        'sanshoku': (2, 1),
        'ikkitsukan': (2, 1),
        'chinitsu': (6, 5),
        'junchan': (3, 2),
      };

      for (final entry in expected.entries) {
        final yaku = getYakuById(entry.key)!;
        expect(yaku.closedHan, entry.value.$1, reason: entry.key);
        expect(yaku.openHan, entry.value.$2, reason: entry.key);
      }
    });

    test('closed-only yaku have no open-hand value', () {
      const closedOnlyIds = {
        'riichi',
        'pinfu',
        'iipeiko',
        'chitoitsu',
        'menzen_tsumo',
        'ippatsu',
        'double_riichi',
        'ryanpeikou',
        'kokushi_musou',
        'chuuren_poutou',
        'tenhou',
        'chiihou',
        'suu_ankou',
      };

      for (final id in closedOnlyIds) {
        expect(getYakuById(id)!.openHan, isNull, reason: id);
      }
    });

    test('getYakuById finds valid IDs', () {
      expect(getYakuById('riichi')!.nameEn, 'Riichi');
      expect(getYakuById('chinitsu')!.closedHan, 6);
      expect(getYakuById('tanyao')!.difficulty, 'Beginner');
    });

    test('getYakuById returns null for invalid ID', () {
      expect(getYakuById('nonexistent'), isNull);
    });

    test('each yaku combos have valid data when present', () {
      for (final y in allYaku) {
        for (final c in y.combos) {
          expect(c.name, isNotEmpty);
          expect(c.totalHan, greaterThan(0));
        }
      }
    });

    test('yakuhai never claims the mutually exclusive tanyao combination', () {
      final comboNames = getYakuById('yakuhai')!.combos.map((c) => c.name);
      expect(comboNames, isNot(contains('Yakuhai + Tanyao')));
      expect(comboNames, contains('Yakuhai + Toitoi'));
    });
  });

  group('YakuDetailScreen', () {
    testWidgets('shows yaku name and key sections for riichi', (tester) async {
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: YakuDetailScreen(yakuId: 'riichi'),
      )));
      await tester.pumpAndSettle();

      expect(find.text('Riichi'), findsWidgets); // AppBar title + content
      expect(find.text('立直'), findsOneWidget);
      expect(find.text('Conditions'), findsOneWidget);
      expect(find.text('Pro Tip'), findsOneWidget);
      expect(find.text('Winning tile'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('yaku-example-analyze')), findsOneWidget);
    });

    testWidgets('every yaku renders without crash', (tester) async {
      for (final y in allYaku) {
        await tester.pumpWidget(ProviderScope(
            child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: YakuDetailScreen(yakuId: y.id),
        )));
        await tester.pump();
        expect(find.text(y.nameEn), findsWidgets, reason: y.id);
        expect(find.byKey(const ValueKey('yaku-example-analyze')),
            y.winningTile == null ? findsNothing : findsOneWidget,
            reason: y.id);
      }
    });

    testWidgets('shows fallback for unknown yaku', (tester) async {
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: const YakuDetailScreen(yakuId: 'bad_id'),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Not found'), findsOneWidget);
    });
  });
}
