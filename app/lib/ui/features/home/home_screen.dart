import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../../domain/use_cases/calculations.dart';
import '../../core/widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.repo,
    required this.onNavigateTab,
    required this.onOpenModule,
  });

  final LifeOsRepository repo;
  final ValueChanged<int> onNavigateTab;
  final ValueChanged<String> onOpenModule;

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final user = repo.user!;
    final data = repo.data;
    final now = DateTime.now();
    final todayHabits = data.habits.where((h) => h.isScheduledOn(now)).toList();
    final todayStats = HabitMetrics.dailyStats(data.habits, data.habitLogs, now);
    final score = repo.lifeScore;
    final currentStreak = HabitMetrics.currentStreak(data.habits, data.habitLogs, asOf: now);
    final bestStreak = HabitMetrics.bestStreak(data.habits, data.habitLogs, asOf: now);
    final weekPct = HabitMetrics.periodConsistency(
      data.habits,
      data.habitLogs,
      now.subtract(const Duration(days: 6)),
      now,
    );
    final monthPct = HabitMetrics.periodConsistency(
      data.habits,
      data.habitLogs,
      now.subtract(const Duration(days: 29)),
      now,
    );
    final yearPct = HabitMetrics.periodConsistency(
      data.habits,
      data.habitLogs,
      DateTime(now.year, 1, 1),
      now,
    );
    final todayTasks = data.tasks.where((t) {
      if (t.completed) return false;
      if (t.dueDate == null) return true;
      return dateKey(t.dueDate!) == dateKey(now) || t.isOverdue;
    }).toList();
    final isEmptyWorkspace = data.goals.isEmpty &&
        data.habits.isEmpty &&
        data.tasks.isEmpty &&
        data.transactions.isEmpty;

    final sectionMap = <String, Widget>{
      'life_score': _buildHeroScoreCard(
        context,
        c,
        todayStats,
        score,
        currentStreak,
        bestStreak,
        weekPct,
        monthPct,
        yearPct,
      ),
      'quick_actions': _buildQuickActions(c),
      'today_habits': _buildTodayHabits(context, c, todayHabits, now),
      'today_tasks': _buildTodayTasks(context, c, todayTasks),
      'core_modules': _buildCoreModulesGrid(c),
      'weekly_overview': _buildWeeklyOverview(c, data, now),
    };

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              sliver: SliverList.list(
                children: [
                  _buildHeader(context, c, user, now),
                  const SizedBox(height: 16),
                  if (repo.syncError != null) ...[
                    LifeCard(
                      padding: const EdgeInsets.all(10),
                      borderColor: c.warning.withValues(alpha: 0.5),
                      child: Row(
                        children: [
                          Icon(Icons.cloud_off_rounded, color: c.warning, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              repo.syncError!,
                              style: TextStyle(color: c.warning, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (isEmptyWorkspace) ...[
                    _buildEmptyBanner(context, c),
                    const SizedBox(height: 16),
                  ],
                  _buildAiShortcutBanner(c),
                  const SizedBox(height: 16),
                  for (final key in data.dashboardSectionOrder)
                    if (sectionMap[key] != null) ...[
                      sectionMap[key]!,
                      const SizedBox(height: 16),
                    ],
                  if (user.showDailyQuote)
                    LifeCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(Icons.format_quote_rounded, color: c.accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Small, measured steps executed consistently outperform intensity.',
                              style: TextStyle(
                                color: c.textSecondary,
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    LifeOsColors c,
    UserProfile user,
    DateTime now,
  ) {
    final firstName = user.name.trim().split(' ').first;
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    return Row(
      children: [
        GestureDetector(
          onTap: () => onNavigateTab(4),
          child: CircleAvatar(
            radius: 23,
            backgroundColor: c.accent.withValues(alpha: 0.22),
            child: Text(
              firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U',
              style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $firstName',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                DateFormat('EEEE, d MMM yyyy · h:mm a').format(now),
                style: TextStyle(color: c.textMuted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Customize Dashboard',
          onPressed: () => _showCustomizeDialog(context),
          icon: Icon(Icons.dashboard_customize_outlined, color: c.textSecondary),
        ),
        IconButton(
          tooltip: 'Focus Timer',
          onPressed: () => onOpenModule('focus'),
          icon: Icon(Icons.timer_outlined, color: c.accent),
        ),
      ],
    );
  }

  Widget _buildEmptyBanner(BuildContext context, LifeOsColors c) {
    return LifeCard(
      borderColor: c.accent.withValues(alpha: 0.45),
      gradient: LinearGradient(
        colors: [
          c.accent.withValues(alpha: 0.16),
          c.surface,
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.rocket_launch_rounded, color: c.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your workspace is clean and real',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'No placeholder metrics are invented. Start adding your own habits & goals, or load the optional sample workspace (Civil Engineering, Fitness & ₹ Finance) to explore every chart.',
            style: TextStyle(color: c.textSecondary, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              GradientButton(
                label: 'Load Sample Data',
                icon: Icons.auto_fix_high_rounded,
                fullWidth: false,
                compact: true,
                onPressed: () async {
                  await repo.loadSampleWorkspaceData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Sample workspace loaded. You can clear it anytime in Profile > Data & Export.')),
                    );
                  }
                },
              ),
              OutlinedButton.icon(
                onPressed: () => onNavigateTab(1),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add First Habit'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAiShortcutBanner(LifeOsColors c) {
    final aiState = repo.aiStatus?.state ?? 'unconfigured';
    final subtitle = switch (aiState) {
      'verified' => 'Gemini connected & verified — tap to plan or analyze',
      'configured_unverified' => 'Key present on backend — tap to verify live connection',
      _ => 'Tap to open workspace · Requires backend AI provider setup',
    };
    return LifeCard(
      onTap: () => onOpenModule('ai'),
      borderColor: c.accent.withValues(alpha: 0.5),
      gradient: LinearGradient(
        colors: [
          c.accent.withValues(alpha: 0.22),
          c.accentSecondary.withValues(alpha: 0.1),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c.accent, c.accentSecondary]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Life Assistant',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(color: c.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, size: 16, color: c.textSecondary),
        ],
      ),
    );
  }

  Widget _buildHeroScoreCard(
    BuildContext context,
    LifeOsColors c,
    HabitDailyStats todayStats,
    LifeScoreResult score,
    int currentStreak,
    int bestStreak,
    double? weekPct,
    double? monthPct,
    double? yearPct,
  ) {
    final scoreValueText = score.score == null ? '—' : '${score.score!.round()}%';
    final scoreLabel = score.score == null
        ? 'No data'
        : score.isComplete
            ? 'Life Score'
            : 'Partial Score';
    final subLabel = todayStats.hasScheduled
        ? 'Today ${todayStats.completedCount}/${todayStats.scheduledCount}'
        : 'No habits due';

    return LifeCard(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _streakBadge(c, Icons.local_fire_department_rounded, '$currentStreak', 'Current\nStreak', c.warning),
              GlowProgressRing(
                percent: score.score ?? todayStats.completionRate,
                centerValue: scoreValueText,
                centerLabel: scoreLabel,
                subLabel: subLabel,
                size: 156,
              ),
              _streakBadge(c, Icons.emoji_events_rounded, '$bestStreak', 'Best\nStreak', c.warning),
            ],
          ),
          if (!score.isComplete && score.score != null) ...[
            const SizedBox(height: 10),
            StatusPill(
              icon: Icons.info_outline_rounded,
              label:
                  'Incomplete: ${score.recordedWeight.round()}/${score.totalWeight.round()}% weight recorded',
              color: c.warning,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _periodTile(c, Icons.calendar_today_rounded, weekPct, 'This Week')),
              const SizedBox(width: 8),
              Expanded(child: _periodTile(c, Icons.bar_chart_rounded, monthPct, 'This Month')),
              const SizedBox(width: 8),
              Expanded(child: _periodTile(c, Icons.star_outline_rounded, yearPct, 'This Year')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _streakBadge(
    LifeOsColors c,
    IconData icon,
    String val,
    String label,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          val,
          style: TextStyle(color: c.textPrimary, fontSize: 22, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: c.textMuted, fontSize: 11, height: 1.2),
        ),
      ],
    );
  }

  Widget _periodTile(LifeOsColors c, IconData icon, double? pct, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 17, color: c.success),
          const SizedBox(height: 4),
          Text(
            pct == null ? '—' : '${pct.round()}%',
            style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, fontSize: 15),
          ),
          Text(
            label,
            style: TextStyle(color: c.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(LifeOsColors c) {
    return Column(
      children: [
        GradientButton(
          label: 'Add Habit',
          icon: Icons.add_rounded,
          onPressed: () => onNavigateTab(1),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onNavigateTab(2),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('Goals'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onOpenModule('planner'),
                icon: const Icon(Icons.calendar_month_outlined, size: 18),
                label: const Text('Planner'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTodayHabits(
    BuildContext context,
    LifeOsColors c,
    List<Habit> habits,
    DateTime now,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: "Today's Habits",
          actionLabel: 'See all',
          onAction: () => onNavigateTab(1),
        ),
        const SizedBox(height: 8),
        if (habits.isEmpty)
          EmptyStateCard(
            icon: Icons.check_circle_outline_rounded,
            title: 'No habits scheduled today',
            message: 'Create a daily or custom recurring habit to track consistency.',
            actionLabel: 'Add Habit',
            onAction: () => onNavigateTab(1),
          )
        else
          ...habits.take(4).map((h) {
            final done = HabitMetrics.isCompletedOn(repo.data.habitLogs, h.id, now);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LifeCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => repo.toggleHabitOnDate(h.id, now),
                child: Row(
                  children: [
                    Icon(
                      done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      color: done ? c.success : c.textMuted,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.title,
                            style: TextStyle(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w600,
                              decoration: done ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          Text(h.targetText, style: TextStyle(color: c.textMuted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(
                      done ? 'Completed' : 'Pending',
                      style: TextStyle(
                        color: done ? c.success : c.warning,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildTodayTasks(
    BuildContext context,
    LifeOsColors c,
    List<TaskItem> tasks,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: "Today's Priorities & Tasks",
          subtitle: '${repo.data.tasks.where((t) => t.completed).length} completed · ${repo.data.tasks.where((t) => t.isOverdue).length} overdue',
          actionLabel: 'Planner',
          onAction: () => onOpenModule('planner'),
        ),
        const SizedBox(height: 8),
        if (tasks.isEmpty)
          EmptyStateCard(
            icon: Icons.event_available_rounded,
            title: 'No pending tasks',
            message: 'Schedule priorities in your daily, weekly, or monthly planner.',
            actionLabel: 'Open Planner',
            onAction: () => onOpenModule('planner'),
          )
        else
          ...tasks.take(3).map((t) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LifeCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => repo.updateTask(
                  t.copyWith(completed: true, completedAt: DateTime.now()),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle_outlined, color: t.isOverdue ? c.danger : c.accent, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600)),
                          Text(
                            '${t.estimatedMinutes} min${t.isOverdue ? " · Overdue" : ""}',
                            style: TextStyle(
                              color: t.isOverdue ? c.danger : c.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PriorityBadge(priority: t.priority),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCoreModulesGrid(LifeOsColors c) {
    final modules = [
      ('planner', 'Planner', 'Tasks & schedule', Icons.calendar_month_rounded, c.accent),
      ('ai', 'AI Assistant', 'Smart support', Icons.psychology_rounded, c.accentSecondary),
      ('focus', 'Focus', 'Pomodoro & time', Icons.timer_rounded, c.info),
      ('journal', 'Journal', 'Notes & reflection', Icons.menu_book_rounded, c.warning),
      ('finance', 'Finance', 'INR budget & savings', Icons.account_balance_wallet_rounded, c.success),
      ('learning', 'Learning', 'Courses & career', Icons.school_rounded, c.accent),
      ('fitness', 'Fitness', 'Workouts & wellness', Icons.fitness_center_rounded, c.success),
      ('projects', 'Projects', 'Kanban & milestones', Icons.workspaces_rounded, c.info),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Core Modules', subtitle: 'Connected to your shared data'),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth > 620 ? 4 : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: modules.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: cols == 4 ? 1.55 : 1.75,
              ),
              itemBuilder: (context, idx) {
                final (key, title, sub, icon, color) = modules[idx];
                return LifeCard(
                  onTap: () => onOpenModule(key),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: c.textMuted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeeklyOverview(LifeOsColors c, LifeOsData data, DateTime now) {
    final days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    return LifeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Weekly Habit Consistency',
            actionLabel: 'Analytics',
            onAction: () => onNavigateTab(3),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: days.map((d) {
              final stats = HabitMetrics.dailyStats(data.habits, data.habitLogs, d);
              final pct = stats.completionRate;
              final h = pct == null ? 8.0 : (8.0 + (pct / 100) * 58.0);
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      pct == null ? '—' : '${pct.round()}%',
                      style: TextStyle(color: c.textMuted, fontSize: 10),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 18,
                      height: h,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: pct == null
                            ? c.surfaceElevated
                            : (pct >= 80
                                ? c.success
                                : pct >= 50
                                    ? c.accent
                                    : c.warning),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('E').format(d).substring(0, 2),
                      style: TextStyle(color: c.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _showCustomizeDialog(BuildContext context) async {
    final labels = {
      'life_score': 'Life Score & Streaks Ring',
      'quick_actions': 'Quick Actions',
      'today_habits': "Today's Habits",
      'today_tasks': "Today's Priorities & Tasks",
      'core_modules': 'Core Modules Grid',
      'weekly_overview': 'Weekly Habit Overview',
    };
    final order = [...repo.data.dashboardSectionOrder];
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Reorder Dashboard Sections'),
          content: SizedBox(
            width: 380,
            child: ReorderableListView(
              shrinkWrap: true,
              onReorderItem: (oldIndex, newIndex) {
                setState(() {
                  final item = order.removeAt(oldIndex);
                  order.insert(newIndex, item);
                });
              },
              children: [
                for (final key in order)
                  ListTile(
                    key: ValueKey(key),
                    leading: const Icon(Icons.drag_handle_rounded),
                    title: Text(labels[key] ?? key),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await repo.setDashboardOrder(order);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Layout'),
            ),
          ],
        ),
      ),
    );
  }
}
