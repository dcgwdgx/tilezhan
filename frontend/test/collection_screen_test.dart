import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tilezhan/features/collection/presentation/collection_screen.dart';
import 'package:tilezhan/features/yaku_detail/presentation/yaku_detail_screen.dart';
import 'package:tilezhan/l10n/generated/app_localizations.dart';

Widget _guide({String language = 'en', double scale = 1}) {
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => const CollectionScreen()),
    GoRoute(
      path: '/hand-analyzer',
      builder: (_, state) => Scaffold(
        appBar: AppBar(leading: const BackButton()),
        body: Text(state.uri.queryParameters['example']!),
      ),
    ),
    GoRoute(
      path: '/yaku/:id',
      builder: (_, state) =>
          YakuDetailScreen(yakuId: state.pathParameters['id']!),
    ),
  ]);
  addTearDown(router.dispose);
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: router,
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
    ),
  );
}

void main() {
  testWidgets('搜索、收藏、详情取消收藏，返回保留筛选并可一键清除', (tester) async {
    await tester.pumpWidget(_guide());
    await tester.pumpAndSettle();
    expect(find.text('39 yaku'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '七対子');
    await tester.pumpAndSettle();
    expect(find.text('1 yaku'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pumpAndSettle();
    expect(
        find.text('Favorites changed for this session only.'), findsOneWidget);
    await tester.tap(find.text('FAVORITES'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('yaku-chitoitsu')));
    await tester.pumpAndSettle();
    expect(find.text('Conditions'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.star));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '七対子');
    expect(find.textContaining('Tap the star'), findsOneWidget);
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(find.text('39 yaku'), findsOneWidget);
    expect(find.text('Beginner'), findsOneWidget);
  });

  testWidgets('七对子示例带入手牌分析，返回后保留搜索词', (tester) async {
    await tester.pumpWidget(_guide());
    await tester.enterText(find.byType(TextField), '七対子');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('yaku-chitoitsu')));
    await tester.pumpAndSettle();
    final example = find.byKey(const ValueKey('yaku-example-analyze'));
    await tester.ensureVisible(example);
    await tester.pumpAndSettle();
    await tester.tap(example);
    await tester.pumpAndSettle();
    expect(find.text('chitoitsu'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Conditions'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '七対子');
  });

  testWidgets('副露筛选排除门清限定役，无匹配时不会显示旧牌', (tester) async {
    await tester.pumpWidget(_guide());
    await tester.enterText(find.byType(TextField), 'riichi');
    await tester.pumpAndSettle();
    expect(find.text('2 yaku'), findsOneWidget);
    await tester.tap(find.text('Open hand allowed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No matches.'), findsOneWidget);
    expect(find.text('Riichi'), findsNothing);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.text('Riichi'), findsNothing);
    expect(find.text('Tanyao (All Simples)'), findsOneWidget);
  });

  for (final (language, title) in [
    ('de', 'Bedingungen'),
    ('fr', 'Conditions')
  ]) {
    testWidgets('窄屏大字查看长役种名及本地化详情：$language', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_guide(language: language, scale: 1.5));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '四暗刻');
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('yaku-suu_ankou'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
