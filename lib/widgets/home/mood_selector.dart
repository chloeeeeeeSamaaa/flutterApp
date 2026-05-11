import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/haptics.dart';

class MoodOption {
  final int score;
  final String emoji;
  final String label;
  final Color color;

  const MoodOption({
    required this.score,
    required this.emoji,
    required this.label,
    required this.color,
  });
}

class MoodSelector extends StatelessWidget {
  final int selectedScore;
  final ValueChanged<MoodOption> onSelect;

  static const List<MoodOption> moods = [
    MoodOption(
      score: 1,
      emoji: '😞',
      label: 'Rough',
      color: AppColors.moodBad,
    ),
    MoodOption(
      score: 2,
      emoji: '😕',
      label: 'Meh',
      color: AppColors.moodTerrible,
    ),
    MoodOption(
      score: 3,
      emoji: '😐',
      label: 'Okay',
      color: AppColors.moodOkay,
    ),
    MoodOption(
      score: 4,
      emoji: '🙂',
      label: 'Good',
      color: AppColors.moodGood,
    ),
    MoodOption(
      score: 5,
      emoji: '😄',
      label: 'Great',
      color: AppColors.moodGreat,
    ),
  ];

  const MoodSelector({
    super.key,
    required this.selectedScore,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: moods.map((mood) {
        final isSelected = mood.score == selectedScore;
        return GestureDetector(
          onTap: () async {
  await Haptics.selection();
  onSelect(mood);
},
          child: AnimatedContainer(
            duration: AppConstants.animMedium,
            curve: Curves.easeOutBack,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? mood.color.withOpacity(0.15)
                  : Colors.transparent,
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusM),
              border: Border.all(
                color: isSelected
                    ? mood.color.withOpacity(0.5)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Emoji with scale animation
                AnimatedScale(
                  scale: isSelected ? 1.3 : 1.0,
                  duration: AppConstants.animMedium,
                  curve: Curves.easeOutBack,
                  child: Text(
                    mood.emoji,
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
                const SizedBox(height: 6),
                // Label
                AnimatedDefaultTextStyle(
                  duration: AppConstants.animFast,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isSelected ? mood.color : AppColors.textMuted,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                  child: Text(mood.label),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}