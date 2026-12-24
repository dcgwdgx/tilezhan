import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'haptic_service.dart';

/// 每个设置独立保存，关闭音效不影响读牌。
enum AudioSetting { effects, voice, haptics }

/// 单个声道只播放最新一次请求，避免快速选牌后迟到的异步加载打断当前声音。
class _AudioChannel {
  AudioPlayer? _player;
  int _request = 0;
  Future<void> _tail = Future<void>.value();

  Future<void> play(String filename, double volume) {
    final ticket = ++_request;
    return _tail = _tail.then((_) async {
      if (ticket != _request) return;
      try {
        final current = _player;
        if (current != null) await current.stop();
        if (ticket != _request) return;
        final player = _player ??= AudioService._createPlayer();
        await player.setVolume(volume);
        if (ticket != _request) return;
        // 加载中可能已切题或静音，不能让旧请求在加载结束时自动播放。
        await player.setSource(AssetSource('sounds/$filename'));
        if (ticket == _request) await player.resume();
      } on Object {
        // 设备无音频输出或插件不可用时，不阻断训练流程。
      }
    });
  }

  Future<void> stop({bool release = false}) {
    _request++;
    if (_player == null) return Future<void>.value();
    return _tail = _tail.then((_) async {
      try {
        if (release) {
          final player = _player;
          _player = null;
          await player?.dispose();
        } else {
          await _player?.stop();
        }
      } on Object {
        // 音频会话已被系统释放。
      }
    });
  }
}

class AudioService {
  AudioService._();

  // 仅在主程序完成初始化且应用处于前台时触发平台插件。
  static bool _active = false;
  static AudioPlayer Function() _createPlayer = () => AudioPlayer();

  @visibleForTesting
  static void setPlayerFactory(AudioPlayer Function()? create) {
    _createPlayer = create ?? () => AudioPlayer();
  }

  static final _effects = _AudioChannel();
  static final _voice = _AudioChannel();
  static final _tileId = RegExp(r'^(?:[mps][1-9]|z[1-7])$');
  static final _settings =
      ValueNotifier<Set<AudioSetting>>(AudioSetting.values.toSet());
  static ValueListenable<Set<AudioSetting>> get settings => _settings;

  static bool get isEnabled => _settings.value.contains(AudioSetting.effects);
  static bool get voiceEnabled => _settings.value.contains(AudioSetting.voice);
  static bool get hapticsEnabled =>
      _settings.value.contains(AudioSetting.haptics);

  static String _key(AudioSetting setting) => 'audio.${setting.name}';

  /// 在 Hive 打开后、首页展示前读取，旧安装沿用原先的默认开启状态。
  static void loadPreferences(Box<dynamic> prefs) {
    _active = true;
    _apply({
      for (final setting in AudioSetting.values)
        if (prefs.get(_key(setting)) != false) setting,
    });
  }

  /// 供会话级总开关和测试使用，不覆盖用户保存的独立偏好。
  static void setEnabled(bool enabled) {
    _apply(enabled ? AudioSetting.values.toSet() : <AudioSetting>{});
  }

  static void _apply(Set<AudioSetting> next) {
    _settings.value = Set.unmodifiable(next);
    if (!isEnabled) unawaited(_effects.stop());
    if (!voiceEnabled) unawaited(_voice.stop());
  }

  static Future<bool> changeSetting(AudioSetting setting, bool enabled) async {
    final next = {..._settings.value};
    if (enabled) {
      next.add(setting);
    } else {
      next.remove(setting);
    }
    _apply(next);
    try {
      await Hive.box('prefs').put(_key(setting), enabled);
      return true;
    } on Object {
      // 本次会话继续尊重刚设置的静音，持久化失败由设置页提示。
      return false;
    }
  }

  static void playTap() => _feedback('tap.wav', 0.66, HapticService.select);
  static void playSlash() =>
      _feedback('slash.wav', 0.78, HapticService.discardSlash);
  static void playCorrect() =>
      _feedback('correct.wav', 0.40, HapticService.correctAnswer);
  static void playWrong() =>
      _feedback('wrong.wav', 0.30, HapticService.wrongAnswer);
  static void playComplete() =>
      _feedback('complete.wav', 0.38, HapticService.complete);
  static void playSaved() => _feedback('saved.wav', 0.59, HapticService.select);
  static void playDeal() => _feedback('deal.wav', 0.88);
  static void playFlip() => _feedback('flip.wav', 0.72);

  static void _feedback(String filename, double volume,
      [Future<void> Function()? vibrate]) {
    if (!_active) return;
    if (isEnabled) unawaited(_effects.play(filename, volume));
    if (hapticsEnabled && vibrate != null) unawaited(_vibrate(vibrate));
  }

  static Future<void> _vibrate(Future<void> Function() vibrate) async {
    try {
      await vibrate();
    } on Object {
      // 部分设备没有触觉反馈能力。
    }
  }

  static Future<void> playVoice(String tileId) async {
    if (!_active || !voiceEnabled || !_tileId.hasMatch(tileId)) return;
    await _voice.play('voice/$tileId.wav', 1);
  }

  static void stopVoice() => unawaited(_voice.stop());

  static void pause() {
    _active = false;
    stopAll();
  }

  static void resume() => _active = true;

  static Future<void> dispose() async {
    _active = false;
    await Future.wait([
      _voice.stop(release: true),
      _effects.stop(release: true),
    ]);
  }

  static void stopAll() {
    stopVoice();
    unawaited(_effects.stop());
  }
}
