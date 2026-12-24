import 'package:flutter/services.dart';

/// 每次操作只发出一次触觉反馈，不让延迟的振动影响下一次操作。
class HapticService {
  HapticService._();

  static Future<void> select() => HapticFeedback.selectionClick();
  static Future<void> correctAnswer() => HapticFeedback.lightImpact();
  static Future<void> wrongAnswer() => HapticFeedback.mediumImpact();
  static Future<void> discardSlash() => HapticFeedback.lightImpact();
  static Future<void> complete() => HapticFeedback.heavyImpact();
}
