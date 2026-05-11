import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class TagData {
  final String tag;
  final Color color;
  final String emoji;

  const TagData({
    required this.tag,
    required this.color,
    required this.emoji,
  });
}

class TagsData {
  static const List<TagData> available = [
    TagData(
      tag: '#work',
      color: AppColors.accent,
      emoji: '💼',
    ),
    TagData(
      tag: '#coding',
      color: Color(0xFF7C5CFC),
      emoji: '💻',
    ),
    TagData(
      tag: '#study',
      color: Color(0xFF34C97B),
      emoji: '📚',
    ),
    TagData(
      tag: '#writing',
      color: Color(0xFFFBBF24),
      emoji: '✍️',
    ),
    TagData(
      tag: '#design',
      color: Color(0xFFEC4899),
      emoji: '🎨',
    ),
    TagData(
      tag: '#reading',
      color: Color(0xFF06B6D4),
      emoji: '📖',
    ),
    TagData(
      tag: '#planning',
      color: Color(0xFFF97316),
      emoji: '🗓️',
    ),
    TagData(
      tag: '#personal',
      color: Color(0xFF8B5CF6),
      emoji: '🌱',
    ),
    TagData(
      tag: '#health',
      color: Color(0xFF10B981),
      emoji: '💪',
    ),
    TagData(
      tag: '#creative',
      color: Color(0xFFE11D48),
      emoji: '🎭',
    ),
    TagData(
      tag: '#research',
      color: Color(0xFF6366F1),
      emoji: '🔬',
    ),
    TagData(
      tag: '#admin',
      color: Color(0xFF64748B),
      emoji: '📋',
    ),
  ];

  // Get TagData by tag string
  static TagData? getTag(String tag) {
    try {
      return available.firstWhere((t) => t.tag == tag);
    } catch (_) {
      return null;
    }
  }

  // Get color for a tag
  static Color colorFor(String tag) {
    return getTag(tag)?.color ?? AppColors.textSecondary;
  }

  // Get emoji for a tag
  static String emojiFor(String tag) {
    return getTag(tag)?.emoji ?? '🏷️';
  }
}