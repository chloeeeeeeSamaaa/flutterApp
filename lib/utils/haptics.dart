import 'package:flutter/services.dart';

class Haptics {
  // Light tap — button presses, selections
  static Future<void> light() async {
    await HapticFeedback.lightImpact();
  }

  // Medium — confirmations, toggles
  static Future<void> medium() async {
    await HapticFeedback.mediumImpact();
  }

  // Heavy — completions, achievements
  static Future<void> heavy() async {
    await HapticFeedback.heavyImpact();
  }

  // Success pattern — session saved, streak updated
  static Future<void> success() async {
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.lightImpact();
  }

  // Error pattern — validation failed
  static Future<void> error() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.heavyImpact();
  }

  // Selection changed — picker, tab change
  static Future<void> selection() async {
    await HapticFeedback.selectionClick();
  }
}