import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/history_provider.dart';
import '../../models/session_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/tags_data.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/tag_chip.dart';

class TagsFilterScreen extends StatefulWidget {
  const TagsFilterScreen({super.key});

  @override
  State<TagsFilterScreen> createState() =>
      _TagsFilterScreenState();
}

class _TagsFilterScreenState extends State<TagsFilterScreen> {
  String? _selectedTag;
  List<SessionModel> _filteredSessions = [];
  bool _isLoading = false;

  Future<void> _filterByTag(String tag) async {
  setState(() {
    _selectedTag = tag;
    _isLoading = true;
    _filteredSessions = [];
  });

  try {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    final firestoreService = FirestoreService();
    final allSessions =
        await firestoreService.fetchSessionsInRange(
      uid: uid,
      fromDateKey: _ninetyDaysAgo(),
      toDateKey: _todayKey(),
    );

    // DEBUG — check what's coming back
    print('Total sessions fetched: ${allSessions.length}');
    for (final s in allSessions) {
      print('Session: ${s.label} | tags: ${s.tags} | dateKey: ${s.dateKey}');
    }
    print('Today key: ${_todayKey()}');
    print('90 days ago: ${_ninetyDaysAgo()}');

    setState(() {
      _filteredSessions = allSessions
          .where((s) => s.tags.contains(tag))
          .toList()
        ..sort((a, b) =>
            b.startedAt.compareTo(a.startedAt));
    });
  } catch (e) {
    print('Error: $e');
    setState(() => _filteredSessions = []);
  } finally {
    setState(() => _isLoading = false);
  }
}

String _ninetyDaysAgo() {
  final date = DateTime.now()
      .subtract(const Duration(days: 90));
  return '${date.year}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String _todayKey() {
  final now = DateTime.now();
  return '${now.year}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
}
int _totalMinutesForTag() {
  return _filteredSessions.fold(
      0, (sum, s) => sum + s.durationMinutes);
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Filter by Tag',
            style: AppTextStyles.titleMedium),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // ── Tag grid ──────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.paddingL,
                AppConstants.paddingM,
                AppConstants.paddingL,
                AppConstants.paddingM,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text('Select a Tag',
                      style: AppTextStyles.titleMedium),
                  const SizedBox(
                      height: AppConstants.paddingM),
                  Wrap(
                    spacing: AppConstants.paddingS,
                    runSpacing: AppConstants.paddingS,
                    children: TagsData.available
                        .map((tagData) => TagChip(
                              tag: tagData.tag,
                              isSelected: _selectedTag ==
                                  tagData.tag,
                              onTap: () =>
                                  _filterByTag(tagData.tag),
                              showEmoji: true,
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ),

          // ── Results ───────────────────────────────────
          if (_selectedTag != null) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.paddingL,
                  AppConstants.paddingM,
                  AppConstants.paddingL,
                  AppConstants.paddingS,
                ),
                child: Row(
                  children: [
                    TagChip(
                      tag: _selectedTag!,
                      isSelected: true,
                    ),
                    const SizedBox(
                        width: AppConstants.paddingM),
                    if (!_isLoading) ...[
                      Text(
                        '${_filteredSessions.length} sessions',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(width: 8),
                      Text('·',
                          style: AppTextStyles.bodyMedium),
                      const SizedBox(width: 8),
                      Text(
                        Helpers.formatDuration(
                            _totalMinutesForTag()),
                        style: AppTextStyles.bodyMedium
                            .copyWith(
                                color: AppColors.accent),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (_isLoading)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(
                        AppConstants.paddingXL),
                    child: CircularProgressIndicator(
                      color: AppColors.accent,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              )
            else if (_filteredSessions.isEmpty)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(
                        AppConstants.paddingXL),
                    child: Column(
                      children: [
                        Text('🏷️',
                            style: const TextStyle(
                                fontSize: 40)),
                        const SizedBox(
                            height:
                                AppConstants.paddingM),
                        Text(
                          'No sessions tagged ${_selectedTag!}',
                          style: AppTextStyles.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final session =
                        _filteredSessions[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.paddingL,
                        0,
                        AppConstants.paddingL,
                        AppConstants.paddingS,
                      ),
                      child: AppCard(
                        child: Row(
                          children: [
                            // Duration
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.accentGlow,
                                borderRadius:
                                    BorderRadius.circular(
                                        AppConstants
                                            .radiusM),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment
                                        .center,
                                children: [
                                  Text(
                                    '${session.durationMinutes}',
                                    style: AppTextStyles
                                        .titleSmall
                                        .copyWith(
                                      color: AppColors
                                          .accentLight,
                                    ),
                                  ),
                                  Text('min',
                                      style: AppTextStyles
                                          .bodySmall
                                          .copyWith(
                                        color: AppColors
                                            .accentLight,
                                        fontSize: 10,
                                      )),
                                ],
                              ),
                            ),
                            const SizedBox(
                                width:
                                    AppConstants.paddingM),

                            // Details
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  Text(session.label,
                                      style: AppTextStyles
                                          .titleSmall),
                                  Text(
                                    '${Helpers.formatDate(session.startedAt)} · ${Helpers.formatTime(session.startedAt)}',
                                    style: AppTextStyles
                                        .bodySmall,
                                  ),
                                  if (session.notes !=
                                          null &&
                                      session.notes!
                                          .isNotEmpty) ...[
                                    const SizedBox(
                                        height: 4),
                                    Text(
                                      session.notes!,
                                      style: AppTextStyles
                                          .bodySmall
                                          .copyWith(
                                        color: AppColors
                                            .textSecondary,
                                        fontStyle:
                                            FontStyle.italic,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow
                                          .ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: _filteredSessions.length,
                ),
              ),
          ],

          const SliverToBoxAdapter(
              child:
                  SizedBox(height: AppConstants.paddingXXL)),
        ],
      ),
    );
  }
}