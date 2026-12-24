import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/audio_service.dart';
import 'core/router/app_router.dart';
import 'core/providers/locale_provider.dart';
import 'l10n/generated/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final prefs = await Hive.openBox('prefs');
  AudioService.loadPreferences(prefs);
  await Hive.openBox('hearts');
  await Hive.openBox('yaku_favorites');
  localeModel.init();
  runApp(const ProviderScope(child: TileSlashApp()));
}

class TileSlashApp extends StatefulWidget {
  const TileSlashApp({super.key});

  @override
  State<TileSlashApp> createState() => _TileSlashAppState();
}

class _TileSlashAppState extends State<TileSlashApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: AudioService.pause,
      onResume: AudioService.resume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(AudioService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeModel,
      builder: (context, _) => MaterialApp.router(
        key: ValueKey(localeModel.locale.languageCode),
        title: 'TileSlash',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        routerConfig: appRouter,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: localeModel.locale,
      ),
    );
  }
}
