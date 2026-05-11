import 'package:flutter/material.dart';
import '../../models/session_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/tags_data.dart';
import '../../utils/theme_ext.dart';
import '../common/app_card.dart';
import '../common/tag_chip.dart';

class SessionCard extends StatelessWidget {
  final SessionModel session;
  final VoidCallback? onDelete;

  const SessionCard({
    super.key,
    required this.session,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Main row ──────────────────────────────────
          Row(
            children: [
              // Duration badge
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.accentGlow,
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM),
                ),
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,
                  children: [
                    Text(
                      '${session.durationMinutes}',
                      style: AppTextStyles.titleMedium
                          .copyWith(
                        color: AppColors.accentLight,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'min',
                      style: AppTextStyles.bodySmall
                          .copyWith(
                        color: AppColors.accentLight,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.paddingM),

              // Label and time
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(session.label,
                        style: AppTextStyles.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      Helpers.formatTime(session.startedAt),
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),

              // Delete button
              if (onDelete != null)
                IconButton(
                  icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.textMuted,
                      size: 18),
                  onPressed: onDelete,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),

          // ── Tags ──────────────────────────────────────
          if (session.tags.isNotEmpty) ...[
            const SizedBox(height: AppConstants.paddingS),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: session.tags
                  .map((tag) => TagChip(
                        tag: tag,
                        small: true,
                        showEmoji: true,
                      ))
                  .toList(),
            ),
          ],

          // ── Notes ─────────────────────────────────────
          if (session.notes != null &&
              session.notes!.isNotEmpty) ...[
            const SizedBox(height: AppConstants.paddingS),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingM,
                vertical: AppConstants.paddingS,
              ),
              decoration: BoxDecoration(
                color: context.appSurfEl,
                borderRadius: BorderRadius.circular(
                    AppConstants.radiusS),
              ),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.notes_rounded,
                    color: AppColors.textMuted,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      session.notes!,
                      style: AppTextStyles.bodySmall
                          .copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}