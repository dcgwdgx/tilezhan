import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilezhan/core/utils/audio_service.dart';
import 'package:tilezhan/features/settings/presentation/settings_screen.dart';
import 'package:tilezhan/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('三个开关独立生效，存储未打开时提醒用户本次仍可使用', (tester) async {
    AudioService.setEnabled(true);
    addTearDown(() => AudioService.setEnabled(true));
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final remaining = AudioSetting.values.toSet();
    for (final setting in AudioSetting.values) {
      final tile = find.byKey(ValueKey('audio-${setting.name}'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      remaining.remove(setting);
      expect(AudioService.settings.value, remaining);
      expect(tester.widget<SwitchListTile>(tile).value, isFalse);
      expect(find.byType(SnackBar), findsOneWidget);
    }
  });
}
