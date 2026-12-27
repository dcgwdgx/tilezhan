import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tilezhan/core/utils/consent_service.dart';
import 'package:tilezhan/core/utils/leaderboard_consent_store.dart';
import 'package:tilezhan/features/leaderboard/domain/leaderboard_service.dart';
import 'package:tilezhan/l10n/generated/app_localizations.dart';

void main() {
  late Directory dir;
  final calls = <http.Request>[];

  Future<bool> report(String name) {
    return http.runWithClient(
      () => LeaderboardService.reportScore(name: name, elo: 1200, streak: 5),
      () => MockClient((request) async {
        calls.add(request);
        return http.Response('{}', 200);
      }),
    );
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('tilezhan-consent-');
    Hive.init(dir.path);
    await Hive.openBox('prefs');
    calls.clear();
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('legacy boolean and a nickname alone never allow a POST', () async {
    await Hive.box('prefs').put('leaderboard_consent', true);
    expect(await report('Existing nickname'), isFalse);
    expect(await report(''), isFalse);
    expect(calls, isEmpty);
  });

  test('affirmative name-bound consent allows only the expected score POST', () async {
    expect(await allowLeaderboardSharing('Allowed'), isTrue);
    expect(await report('Different name'), isFalse);
    expect(await report('Allowed'), isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'POST');
    expect(calls.single.url.path, endsWith('/leaderboard/report'));
    expect(calls.single.url.queryParameters,
        {'name': 'Allowed', 'elo': '1200', 'streak': '5'});
  });

  test('revocation blocks future reports and removes the stored consent', () async {
    expect(await allowLeaderboardSharing('Allowed'), isTrue);
    final stopped = stopLeaderboardSharing();
    expect(await report('Allowed'), isFalse);
    expect(await stopped, isTrue);
    expect(Hive.box('prefs').containsKey(leaderboardConsentKey), isFalse);
    await Hive.close();
    await Hive.openBox('prefs');
    expect(await report('Allowed'), isFalse);
    expect(calls, isEmpty);
  });

  test('consent survives box reopen and may be revoked before a name change', () async {
    expect(await allowLeaderboardSharing('Old'), isTrue);
    await Hive.close();
    await Hive.openBox('prefs');
    expect(hasLeaderboardConsent('Old'), isTrue);
    expect(await stopLeaderboardSharing(), isTrue);
    expect(await report('Old'), isFalse);
    expect(await report('New'), isFalse);
    expect(await allowLeaderboardSharing('New'), isTrue);
    expect(await report('New'), isTrue);
    expect(calls, hasLength(1));
  });

  test('unavailable storage fails closed', () async {
    await Hive.close();
    expect(await report('Anyone'), isFalse);
    expect(await allowLeaderboardSharing('Anyone'), isFalse);
    expect(calls, isEmpty);
  });

  for (final choice in ['Not now', 'Allow sharing', 'dismiss']) {
    testWidgets('dialog choice: $choice', (tester) async {
      bool? decision;
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(body: Builder(builder: (context) =>
          TextButton(onPressed: () async {
            decision = await showLeaderboardConsentDialog(context);
          }, child: const Text('Open')))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.textContaining('lifetime streak'), findsOneWidget);
      if (choice == 'dismiss') {
        await tester.tapAt(const Offset(5, 5));
      } else {
        await tester.tap(find.text(choice));
      }
      await tester.pumpAndSettle();
      expect(decision, choice == 'Allow sharing');
      // The UI dialog itself never uploads or writes consent.
      expect(calls, isEmpty);
      expect(Hive.box('prefs').containsKey(leaderboardConsentKey), isFalse);
    });
  }
}
