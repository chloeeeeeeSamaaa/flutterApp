import 'package:flutter/material.dart';
import 'app_colors.dart';

/// BuildContext extension that returns the correct color for the
/// currently active theme (dark or light).
///
/// Usage:  context.appSurface,  context.appBorder,  etc.
extension AppThemeExt on BuildContext {
  bool get _dark => Theme.of(this).brightness == Brightness.dark;

  /// Page scaffold / screen background
  Color get appBg => Theme.of(this).scaffoldBackgroundColor;

  /// Card / panel background
  Color get appSurface => Theme.of(this).colorScheme.surface;

  /// Slightly elevated surface (text-field fills, inner containers)
  Color get appSurfEl =>
      _dark ? const Color(0xFF1C1C27) : const Color(0xFFF0F0F5);

  /// Dividers and subtle borders
  Color get appBorder =>
      _dark ? const Color(0xFF2A2A3A) : const Color(0xFFE0E0E8);

  /// Primary text (inherits from theme by default, but useful for
  /// explicit assignments inside non-Text widgets)
  Color get appTextPrim => Theme.of(this).colorScheme.onSurface;

  /// Secondary / caption text
  Color get appTextSec =>
      _dark ? AppColors.textSecondary : const Color(0xFF6B6B80);

  /// Muted / metadata text
  Color get appTextMuted =>
      _dark ? AppColors.textMuted : const Color(0xFF999999);
}
