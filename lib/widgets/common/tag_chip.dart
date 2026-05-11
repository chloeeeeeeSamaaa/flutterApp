import 'package:flutter/material.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/tags_data.dart';

class TagChip extends StatelessWidget {
  final String tag;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool showEmoji;
  final bool small;

  const TagChip({
    super.key,
    required this.tag,
    this.isSelected = false,
    this.onTap,
    this.showEmoji = true,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = TagsData.colorFor(tag);
    final emoji = TagsData.emojiFor(tag);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animFast,
        padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 10,
          vertical: small ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(
              AppConstants.radiusCircle),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.7)
                : color.withValues(alpha: 0.25),
            width: isSelected ? 1.2 : 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showEmoji) ...[
              Text(
                emoji,
                style: TextStyle(
                    fontSize: small ? 10 : 12),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              tag,
              style: AppTextStyles.bodySmall.copyWith(
                color: color,
                fontWeight: isSelected
                    ? FontWeight.w600
                    : FontWeight.w400,
                fontSize: small ? 10 : 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}