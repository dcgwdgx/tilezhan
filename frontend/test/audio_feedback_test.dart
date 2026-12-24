import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:tilezhan/core/utils/audio_service.dart';

/// 不初始化原生插件，允许测试模拟正在加载的音频。
class _Player extends Fake implements AudioPlayer {
  final played = <String>[];
  final loading = Completer<void>();
  Completer<void>? blocked;
  String? path;
  int stops = 0;
  bool failLoad = false;
  bool released = false;

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setSource(Source source) async {
    if (failLoad) throw StateError('模拟音频设备暂不可用');
    path = (source as AssetSource).path;
    if (!loading.isCompleted) loading.complete();
    await blocked?.future;
  }

  @override
  Future<void> resume() async => played.add(path!);

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> dispose() async {
    released = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('音效与 34 张牌的读音均已打包为有效 WAV', () async {
    final files = [
      for (final name in [
        'tap',
        'flip',
        'slash',
        'deal',
        'correct',
        'wrong',
        'saved',
        'complete'
      ])
        '$name.wav',
      for (final suit in ['m', 'p', 's', 'z'])
        for (var i = 1; i <= (suit == 'z' ? 7 : 9); i++) 'voice/$suit$i.wav',
    ];
    for (final name in files) {
      final data = await rootBundle.load('assets/sounds/$name');
      expect(data.lengthInBytes, greaterThan(44), reason: name);
      expect(data.getUint32(0), 0x52494646, reason: name);
      expect(data.getUint32(8), 0x57415645, reason: name);
    }
  });

  group('声音偏好和播放时序', () {
    late Directory folder;
    late Box<dynamic> prefs;
    late _Player player;

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('tilezhan_audio_');
      Hive.init(folder.path);
      prefs = await Hive.openBox('prefs');
      await prefs.put('audio.haptics', false);
      player = _Player();
      AudioService.setPlayerFactory(() => player);
      AudioService.loadPreferences(prefs);
    });

    tearDown(() async {
      await AudioService.dispose();
      AudioService.setPlayerFactory(null);
      AudioService.setEnabled(true);
      await Hive.close();
      await folder.delete(recursive: true);
    });

    test('旧安装默认开启，独立偏好跨重启保存且不改语言', () async {
      await prefs.clear();
      await prefs.put('app_language', 'de');
      AudioService.loadPreferences(prefs);
      expect(AudioService.settings.value, AudioSetting.values.toSet());
      expect(await AudioService.changeSetting(AudioSetting.effects, false),
          isTrue);
      expect(await AudioService.changeSetting(AudioSetting.haptics, false),
          isTrue);
      AudioService.setEnabled(true);
      await prefs.close();
      prefs = await Hive.openBox('prefs');
      AudioService.loadPreferences(prefs);
      expect(AudioService.settings.value, {AudioSetting.voice});
      expect(prefs.get('app_language'), 'de');
      AudioService.playTap();
      await AudioService.playVoice('z7');
      expect(player.played, ['sounds/voice/z7.wav']);
    });

    test('多次快速读牌只播放最后一张，加载期间静音可取消', () async {
      final gate = player.blocked = Completer<void>();
      final first = AudioService.playVoice('m1');
      await player.loading.future;
      final second = AudioService.playVoice('m2');
      final last = AudioService.playVoice('p5');
      gate.complete();
      await Future.wait([first, second, last]);
      expect(player.played, ['sounds/voice/p5.wav']);
      final pending = AudioService.playVoice('z1');
      final muted = AudioService.changeSetting(AudioSetting.voice, false);
      await pending;
      expect(await muted, isTrue);
      await AudioService.playVoice('s7');
      expect(player.played, ['sounds/voice/p5.wav']);
    });

    test('关闭读牌不影响音效，退到后台停止播放且不会补播', () async {
      await AudioService.changeSetting(AudioSetting.voice, false);
      AudioService.playTap();
      AudioService.playSaved();
      await Future<void>.delayed(Duration.zero);
      expect(player.played, ['sounds/saved.wav']);
      AudioService.pause();
      AudioService.playWrong();
      await Future<void>.delayed(Duration.zero);
      expect(player.stops, greaterThan(0));
      AudioService.resume();
      await AudioService.playVoice('p1');
      expect(player.played, ['sounds/saved.wav']);
      AudioService.playComplete();
      await Future<void>.delayed(Duration.zero);
      expect(player.played.last, 'sounds/complete.wav');
      await AudioService.dispose();
      expect(player.released, isTrue);
    });

    test('加载未完成时退到后台，再返回也不补播旧牌', () async {
      final gate = player.blocked = Completer<void>();
      final pending = AudioService.playVoice('m3');
      await player.loading.future;
      AudioService.pause();
      AudioService.resume();
      gate.complete();
      await pending;
      await AudioService.playVoice('z5');
      expect(player.played, ['sounds/voice/z5.wav']);
    });

    test('加载失败后同一声道仍能播放下一次请求', () async {
      player.failLoad = true;
      await AudioService.playVoice('s2');
      player.failLoad = false;
      await AudioService.playVoice('p8');
      expect(player.played, ['sounds/voice/p8.wav']);
    });

    test('忽略非法牌号，偏好写入失败时本次仍静音', () async {
      for (final id in ['p0', 'm10', 's-1', 'z8', '../tap', '']) {
        await AudioService.playVoice(id);
      }
      expect(player.played, isEmpty);
      await prefs.close();
      expect(
          await AudioService.changeSetting(AudioSetting.voice, false), isFalse);
      expect(AudioService.voiceEnabled, isFalse);
      expect(AudioService.isEnabled, isTrue);
    });
  });
}
