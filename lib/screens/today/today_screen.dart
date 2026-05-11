import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/intention_provider.dart';
import '../../providers/session_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/error_snackbar.dart';
import '../../widgets/home/intention_card.dart';
import '../../widgets/home/progress_ring.dart';
import '../../widgets/home/session_card.dart';
import '../../widgets/home/streak_badge.dart';
import '../timer/timer_screen.dart';
import '../../providers/goal_provider.dart';
import '../../widgets/home/goal_picker_sheet.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  // Daily focus goal in minutes
 

  @override
  void initState() {
    super.initState();
    // Load data once the widget is ready
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
  final uid = context.read<AuthProvider>().user?.uid;
  if (uid == null) return;

  // Load goal from user data
  final user = context.read<AuthProvider>().user;
  if (user != null) {
    context
        .read<GoalProvider>()
        .loadFromUser(user.dailyGoalMinutes);
  }

  await Future.wait([
    context.read<IntentionProvider>().loadTodayIntention(uid),
    context.read<SessionProvider>().loadTodaySessions(uid),
  ]);
}

  // Show bottom sheet to set/edit intention
  void _showIntentionSheet(BuildContext context) {
    
    final intentionProvider = context.read<IntentionProvider>();
    final uid = context.read<AuthProvider>().user?.uid;
    final controller = TextEditingController(
      text: intentionProvider.todayIntention?.text ?? '',
    );
    

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusXL),
        ),
      ),
      // Use the sheet's own context so viewInsets updates when
      // the keyboard opens, keeping the Save button visible.
      builder: (sheetCtx) => SingleChildScrollView(
        reverse: true,
        child: Padding(
          padding: EdgeInsets.only(
            left: AppConstants.paddingL,
            right: AppConstants.paddingL,
            top: AppConstants.paddingL,
            bottom:
                MediaQuery.of(sheetCtx).viewInsets.bottom +
                    AppConstants.paddingXL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.appBorder,
                    borderRadius: BorderRadius.circular(
                        AppConstants.radiusCircle),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.paddingL),

              Text("Today's Intention",
                  style: AppTextStyles.titleLarge),
              const SizedBox(height: AppConstants.paddingS),
              Text(
                'What is the one thing that will make today a success?',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: AppConstants.paddingL),

              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 3,
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  hintText:
                      'e.g. Finish the product design specs...',
                  hintStyle: AppTextStyles.bodyMedium
                      .copyWith(fontStyle: FontStyle.italic),
                  filled: true,
                  fillColor: context.appSurfEl,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                        AppConstants.radiusM),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.paddingL),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (controller.text.trim().isEmpty) return;
                    final success =
                        await intentionProvider.saveIntention(
                      uid: uid!,
                      text: controller.text.trim(),
                    );
                    if (context.mounted) {
                      Navigator.pop(context);
                      if (!success) {
                        ErrorSnackbar.show(context,
                            'Failed to save intention.');
                      }
                    }
                  },
                  child: const Text('Set Intention'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Confirm and delete a session
  void _confirmDeleteSession(BuildContext context, String sessionId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
        ),
        title: Text('Delete Session?', style: AppTextStyles.titleMedium),
        content: Text(
          'This session will be permanently removed.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context
                  .read<SessionProvider>()
                  .deleteSession(sessionId);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final intentions = context.watch<IntentionProvider>();
    final sessions = context.watch<SessionProvider>();

     final goalMinutes = context.watch<GoalProvider>().dailyGoalMinutes;

    final user = auth.user;
    final greeting = Helpers.getGreeting();
    final dateLabel = Helpers.formatDate(DateTime.now());

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: context.appSurface,
          onRefresh: _loadData,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── App Bar ──────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.paddingL,
                    AppConstants.paddingL,
                    AppConstants.paddingL,
                    0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$greeting,',
                            style: AppTextStyles.bodyMedium,
                          ),
                          Text(
                            user?.displayName ?? 'Friend',
                            style: AppTextStyles.titleLarge,
                          ),
                        ],
                      ),
                      StreakBadge(
                        streakDays: user?.currentStreak ?? 0,
                      ),
                    ],
                  ),
                ),
              ),

              // ── Date ─────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.paddingL,
                    AppConstants.paddingS,
                    AppConstants.paddingL,
                    AppConstants.paddingL,
                  ),
                  child: Text(
                    dateLabel,
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ),

              // ── Progress Ring ─────────────────────────────
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: AppConstants.paddingM),
                    child: ProgressRing(
                      progress: sessions
                          .progressTowardGoal(goalMinutes),
                      totalMinutes: sessions.totalMinutesToday,
                      goalMinutes: goalMinutes,
                      size: 200,
                    ),
                  ),
                ),
              ),

              // ── Stats Row ────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL,
                  ),
                  child: Row(
                    children: [
                      _StatChip(
                        icon: Icons.timer_outlined,
                        label:
                            '${sessions.sessionCountToday} sessions',
                      ),
                      const SizedBox(width: AppConstants.paddingS),
                      _StatChip(
                        icon: Icons.local_fire_department_outlined,
                        label: Helpers.formatDuration(
                            sessions.totalMinutesToday),
                        color: AppColors.streakFire,
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                  child: SizedBox(height: AppConstants.paddingL)),

              // ── Intention Card ────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL,
                  ),
                  child: IntentionCard(
                    intention: intentions.todayIntention,
                    onTap: () => _showIntentionSheet(context),
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                  child: SizedBox(height: AppConstants.paddingL)),

              // ── Start Focus Button ────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL,
                  ),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.play_circle_filled_rounded,
                        size: 20),
                    label: const Text('Start Focus Session'),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const TimerScreen()),
                      );
                      // Reload sessions when returning from timer
                      if (context.mounted) {
                        final uid = auth.user?.uid;
                        if (uid != null) {
                          context
                              .read<SessionProvider>()
                              .loadTodaySessions(uid);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                  child: SizedBox(height: AppConstants.paddingL)),

              // ── Sessions Header ───────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Today's Sessions",
                        style: AppTextStyles.titleMedium,
                      ),
                      if (sessions.sessionCountToday > 0)
                        Text(
                          '${sessions.sessionCountToday} logged',
                          style: AppTextStyles.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                  child: SizedBox(height: AppConstants.paddingM)),

              // ── Sessions List ─────────────────────────────
              sessions.isLoading
                  ? const SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppConstants.paddingXL),
                          child: CircularProgressIndicator(
                            color: AppColors.accent,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    )
                  : sessions.todaySessions.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL,
                            ),
                            child: _EmptySessionsCard(),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final session =
                                  sessions.todaySessions[index];
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppConstants.paddingL,
                                  0,
                                  AppConstants.paddingL,
                                  AppConstants.paddingS,
                                ),
                                child: SessionCard(
                                  session: session,
                                  onDelete: () =>
                                      _confirmDeleteSession(
                                          context, session.id),
                                ),
                              );
                            },
                            childCount:
                                sessions.todaySessions.length,
                          ),
                        ),

              // Bottom padding
              const SliverToBoxAdapter(
                  child: SizedBox(height: AppConstants.paddingXXL)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Small helpers ──────────────────────────────────────────

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _StatChip({
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppConstants.radiusCircle),
        border: Border.all(color: context.appBorder, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 14,
              color: color ?? AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(
              color: color ?? AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySessionsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.paddingXL),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(color: context.appBorder, width: 0.5),
      ),
      child: Column(
        children: [
          Icon(Icons.hourglass_empty_rounded,
              color: AppColors.textMuted, size: 36),
          const SizedBox(height: AppConstants.paddingM),
          Text(
            'No sessions yet today',
            style: AppTextStyles.titleSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingS),
          Text(
            'Tap "Start Focus Session" above\nto log your first deep work block.',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}