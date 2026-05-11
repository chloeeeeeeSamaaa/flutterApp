import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/challenge_provider.dart';
import '../../models/challenge_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/theme_ext.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/error_snackbar.dart';
import 'challenge_detail_screen.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    await context.read<ChallengeProvider>().loadChallenges(uid);
  }

  void _openChallenge(ChallengeModel challenge) {
    context.read<ChallengeProvider>().selectChallenge(challenge);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ChallengeDetailScreen(challenge: challenge),
      ),
    ).then((_) => _loadData()); // Reload on return
  }

  @override
  Widget build(BuildContext context) {
    final challenges = context.watch<ChallengeProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.paddingL,
                AppConstants.paddingL,
                AppConstants.paddingL,
                AppConstants.paddingM,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Challenges',
                      style: AppTextStyles.displayMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Optional public focus challenges',
                    style: AppTextStyles.bodyMedium,
                  ),
                ],
              ),
            ),

            // ── Tab bar ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL),
              child: Container(
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM),
                  border: Border.all(
                      color: context.appBorder, width: 0.5),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(
                        AppConstants.radiusM - 2),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelStyle: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textOnAccent,
                  ),
                  unselectedLabelStyle:
                      AppTextStyles.labelMedium,
                  labelColor: AppColors.textOnAccent,
                  unselectedLabelColor: AppColors.textSecondary,
                  tabs: const [
                    Tab(text: 'Active'),
                    Tab(text: 'My Challenges'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppConstants.paddingM),

            // ── Tab content ──────────────────────────────
            Expanded(
              child: challenges.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accent,
                        strokeWidth: 2,
                      ),
                    )
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        // Active challenges tab
                        _ActiveChallengesTab(
                          onOpen: _openChallenge,
                        ),
                        // My challenges tab
                        _MyChallengesTab(
                          onOpen: _openChallenge,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Active challenges tab ──────────────────────────────────

class _ActiveChallengesTab extends StatelessWidget {
  final ValueChanged<ChallengeModel> onOpen;

  const _ActiveChallengesTab({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final challenges = context.watch<ChallengeProvider>();
    final active = challenges.activeChallenges;

    if (active.isEmpty) {
      return _EmptyChallenges(
        icon: Icons.event_available_outlined,
        message: 'No active challenges right now.\nCheck back soon!',
      );
    }

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: context.appSurface,
      onRefresh: () async {
        final uid = context.read<AuthProvider>().user?.uid;
        if (uid != null) {
          await context
              .read<ChallengeProvider>()
              .loadChallenges(uid);
        }
      },
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingL),
        itemCount: active.length,
        separatorBuilder: (_, __) =>
            const SizedBox(height: AppConstants.paddingM),
        itemBuilder: (_, index) => _ChallengeCard(
          challenge: active[index],
          onTap: () => onOpen(active[index]),
        ),
      ),
    );
  }
}

// ── My challenges tab ──────────────────────────────────────

class _MyChallengesTab extends StatelessWidget {
  final ValueChanged<ChallengeModel> onOpen;

  const _MyChallengesTab({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final challenges = context.watch<ChallengeProvider>();
    final memberships = challenges.userMemberships;

    if (memberships.isEmpty) {
      return _EmptyChallenges(
        icon: Icons.flag_outlined,
        message:
            'You have not joined any challenges yet.\nTap Active to browse!',
      );
    }

    // Get challenge models for joined challenges
    final joined = challenges.challenges
        .where((c) =>
            memberships.any((m) => m.challengeId == c.id))
        .toList();

    return ListView.separated(
      padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingL),
      itemCount: joined.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: AppConstants.paddingM),
      itemBuilder: (_, index) {
        final challenge = joined[index];
        final membership =
            challenges.getMembership(challenge.id);
        return _JoinedChallengeCard(
          challenge: challenge,
          membership: membership,
          onTap: () => onOpen(challenge),
        );
      },
    );
  }
}

// ── Challenge card (browse) ────────────────────────────────

class _ChallengeCard extends StatelessWidget {
  final ChallengeModel challenge;
  final VoidCallback onTap;

  const _ChallengeCard({
    required this.challenge,
    required this.onTap,
  });

  Color get _categoryColor {
    switch (challenge.category) {
      case 'Consistency':
        return AppColors.success;
      case 'Endurance':
        return AppColors.warning;
      default:
        return AppColors.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isJoined = context
        .watch<ChallengeProvider>()
        .isJoined(challenge.id);

    return AppCard(
      onTap: onTap,
      border: Border.all(
        color: isJoined
            ? AppColors.accent.withValues(alpha: 0.4)
            : context.appBorder,
        width: isJoined ? 1 : 0.5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              // Emoji icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _categoryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM),
                ),
                child: Center(
                  child: Text(
                    challenge.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.paddingM),

              // Title and category
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(challenge.title,
                        style: AppTextStyles.titleSmall),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _categoryColor
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusCircle),
                          ),
                          child: Text(
                            challenge.category,
                            style: AppTextStyles.bodySmall
                                .copyWith(
                              color: _categoryColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isJoined) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accentGlow,
                              borderRadius: BorderRadius.circular(
                                  AppConstants.radiusCircle),
                            ),
                            child: Text(
                              'Joined',
                              style: AppTextStyles.bodySmall
                                  .copyWith(
                                color: AppColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 20),
            ],
          ),

          const SizedBox(height: AppConstants.paddingM),

          // Description
          Text(
            challenge.description,
            style: AppTextStyles.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: AppConstants.paddingM),

          // Stats row
          Row(
            children: [
              _InfoChip(
                icon: Icons.timer_outlined,
                label: Helpers.formatDuration(
                    challenge.goalMinutes),
                color: AppColors.accent,
              ),
              const SizedBox(width: AppConstants.paddingS),
              _InfoChip(
                icon: Icons.calendar_today_outlined,
                label: '${challenge.daysRemaining}d left',
                color: challenge.daysRemaining <= 2
                    ? AppColors.error
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: AppConstants.paddingS),
              _InfoChip(
                icon: Icons.people_outline_rounded,
                label: '${challenge.participantCount}',
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Joined challenge card (with progress) ─────────────────

class _JoinedChallengeCard extends StatelessWidget {
  final ChallengeModel challenge;
  final ChallengeMember? membership;
  final VoidCallback onTap;

  const _JoinedChallengeCard({
    required this.challenge,
    required this.membership,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final progress =
        membership?.progressPercent(challenge.goalMinutes) ?? 0;
    final logged = membership?.minutesLogged ?? 0;
    final isCompleted = membership?.isCompleted ?? false;

    return AppCard(
      onTap: onTap,
      border: Border.all(
        color: isCompleted
            ? AppColors.success.withValues(alpha: 0.4)
            : AppColors.accent.withValues(alpha: 0.3),
        width: 1,
      ),
      backgroundColor: isCompleted
          ? AppColors.successLight
          : AppColors.accentGlow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(challenge.emoji,
                  style: const TextStyle(fontSize: 28)),
              const SizedBox(width: AppConstants.paddingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(challenge.title,
                        style: AppTextStyles.titleSmall),
                    Text(
                      isCompleted
                          ? '✅ Completed!'
                          : '${challenge.daysRemaining} days remaining',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isCompleted
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 20),
            ],
          ),

          const SizedBox(height: AppConstants.paddingM),

          // Progress bar
          ClipRRect(
            borderRadius:
                BorderRadius.circular(AppConstants.radiusCircle),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: context.appBorder,
              valueColor: AlwaysStoppedAnimation<Color>(
                isCompleted
                    ? AppColors.success
                    : AppColors.accent,
              ),
              minHeight: 6,
            ),
          ),

          const SizedBox(height: AppConstants.paddingS),

          // Progress label
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${Helpers.formatDuration(logged)} logged',
                style: AppTextStyles.bodySmall.copyWith(
                  color: isCompleted
                      ? AppColors.success
                      : AppColors.accentLight,
                ),
              ),
              Text(
                'Goal: ${Helpers.formatDuration(challenge.goalMinutes)}',
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Empty state ────────────────────────────────────────────

class _EmptyChallenges extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyChallenges({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.textMuted, size: 48),
            const SizedBox(height: AppConstants.paddingL),
            Text(
              message,
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Small chip ─────────────────────────────────────────────

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: AppTextStyles.bodySmall
                .copyWith(color: color)),
      ],
    );
  }
}