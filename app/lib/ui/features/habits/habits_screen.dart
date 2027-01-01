import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../../domain/use_cases/calculations.dart';
import '../../core/widgets.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  String _filter = 'All'; // All | Today | Weekly | Monthly | Paused | Archived
  String _categoryFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final data = widget.repo.data;
    final now = DateTime.now();
    final todayStats = HabitMetrics.dailyStats(data.habits, data.habitLogs, now);
    final missedToday = HabitMetrics.missedToday(data.habits, data.habitLogs, now);
    final streak = HabitMetrics.currentStreak(data.habits, data.habitLogs, asOf: now);

    final categories = {'All', ...data.habits.map((h) => h.category)}.toList();
    final filtered = data.habits.where((h) {
      final matchesCat = _categoryFilter == 'All' || h.category == _categoryFilter;
      if (!matchesCat) return false;
      return switch (_filter) {
        'Today' => h.isScheduledOn(now),
        'Weekly' => h.status == HabitStatus.active &&
            (h.frequency == HabitFrequency.weekly || h.frequency == HabitFrequency.custom),
        'Monthly' => h.status == HabitStatus.active && h.frequency == HabitFrequency.monthly,
        'Paused' => h.status == HabitStatus.paused,
        'Archived' => h.status == HabitStatus.archived,
        _ => h.status == HabitStatus.active,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: c.accent),
              onPressed: () => _openHabitEditor(),
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              tooltip: 'Add Habit',
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Today', 'Weekly', 'Monthly', 'Paused', 'Archived']
                  .map(
                    (tab) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(tab),
                        selected: _filter == tab,
                        onSelected: (_) => setState(() => _filter = tab),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: LifeCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today', style: TextStyle(color: c.textMuted, fontSize: 11.5)),
                      const SizedBox(height: 4),
                      Text(
                        todayStats.hasScheduled
                            ? '${todayStats.completionRate!.round()}%'
                            : '—',
                        style: TextStyle(color: c.success, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${todayStats.completedCount}/${todayStats.scheduledCount} scheduled',
                        style: TextStyle(color: c.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LifeCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Streak', style: TextStyle(color: c.textMuted, fontSize: 11.5)),
                      const SizedBox(height: 4),
                      Text(
                        '${streak}d',
                        style: TextStyle(color: c.warning, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      Text('Active days', style: TextStyle(color: c.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LifeCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Remaining', style: TextStyle(color: c.textMuted, fontSize: 11.5)),
                      const SizedBox(height: 4),
                      Text(
                        '$missedToday',
                        style: TextStyle(
                          color: missedToday > 0 ? c.danger : c.success,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text('Today due', style: TextStyle(color: c.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (categories.length > 2) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: categories
                    .map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(cat),
                          selected: _categoryFilter == cat,
                          onSelected: (_) => setState(() => _categoryFilter = cat),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.repeat_rounded,
              title: 'No habits in this view',
              message: 'Add daily, weekly, monthly, or custom-day habits to build consistency.',
              actionLabel: 'Create Habit',
              onAction: () => _openHabitEditor(),
            )
          else
            ...filtered.map((h) => _buildHabitTile(c, h, now)),
          const SizedBox(height: 18),
          _buildHeatmapCard(c, data, now),
        ],
      ),
    );
  }

  Widget _buildHabitTile(LifeOsColors c, Habit h, DateTime now) {
    final scheduledToday = h.isScheduledOn(now);
    final doneToday = HabitMetrics.isCompletedOn(widget.repo.data.habitLogs, h.id, now);
    final consistency = HabitMetrics.habitConsistencyLastDays(
      h,
      widget.repo.data.habitLogs,
      30,
      asOf: now,
    );
    final iconColor = habitColorFor(h.iconKey, c);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LifeCard(
        padding: const EdgeInsets.all(14),
        onTap: () => _openHabitEditor(existing: h),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(habitIconFor(h.iconKey), color: iconColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              h.title,
                              style: TextStyle(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (h.polarity == HabitPolarity.negative)
                            StatusPill(label: 'Avoid', color: c.danger),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${h.targetText} · ${h.category} · ${h.frequency.label}${h.reminderTime.isNotEmpty ? " · ${h.reminderTime}" : ""}',
                        style: TextStyle(color: c.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (scheduledToday)
                  IconButton(
                    tooltip: doneToday ? 'Mark incomplete' : 'Mark complete',
                    onPressed: () => widget.repo.toggleHabitOnDate(h.id, now),
                    icon: Icon(
                      doneToday ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      color: doneToday ? c.success : c.textMuted,
                      size: 32,
                    ),
                  )
                else
                  StatusPill(
                    label: h.status == HabitStatus.active ? 'Off day' : h.status.label,
                    color: c.textMuted,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ((consistency ?? 0) / 100).clamp(0, 1),
                      minHeight: 7,
                      backgroundColor: c.surfaceElevated,
                      color: iconColor,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  consistency == null ? 'No scheduled days' : '${consistency.round()}% (30d)',
                  style: TextStyle(
                    color: c.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, size: 18, color: c.textMuted),
                  onSelected: (action) async {
                    if (action == 'edit') {
                      _openHabitEditor(existing: h);
                    } else if (action == 'pause') {
                      await widget.repo.updateHabit(h.copyWith(status: HabitStatus.paused));
                    } else if (action == 'resume') {
                      await widget.repo.updateHabit(h.copyWith(status: HabitStatus.active));
                    } else if (action == 'archive') {
                      await widget.repo.updateHabit(h.copyWith(status: HabitStatus.archived));
                    } else if (action == 'delete') {
                      await widget.repo.deleteHabit(h.id);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (h.status == HabitStatus.active)
                      const PopupMenuItem(value: 'pause', child: Text('Pause')),
                    if (h.status != HabitStatus.active)
                      const PopupMenuItem(value: 'resume', child: Text('Resume')),
                    if (h.status != HabitStatus.archived)
                      const PopupMenuItem(value: 'archive', child: Text('Archive')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeatmapCard(LifeOsColors c, LifeOsData data, DateTime now) {
    final days = List.generate(35, (i) => now.subtract(Duration(days: 34 - i)));
    return LifeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '35-Day Completion Heatmap',
            subtitle: 'Unscheduled days are neutral and never counted as missed',
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (_, idx) {
              final d = days[idx];
              final s = HabitMetrics.dailyStats(data.habits, data.habitLogs, d);
              final pct = s.completionRate;
              Color fill;
              if (pct == null) {
                fill = c.surfaceElevated;
              } else if (pct >= 100) {
                fill = c.success;
              } else if (pct >= 50) {
                fill = c.warning.withValues(alpha: 0.85);
              } else if (pct > 0) {
                fill = c.accent.withValues(alpha: 0.6);
              } else {
                fill = c.danger.withValues(alpha: 0.55);
              }
              return Tooltip(
                message:
                    '${DateFormat("d MMM").format(d)}: ${pct == null ? "No scheduled habits" : "${s.completedCount}/${s.scheduledCount} (${pct.round()}%)"}',
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: pct == null ? c.textMuted : Colors.white,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _legend(c.success, '100%'),
              _legend(c.warning, '50–99%'),
              _legend(c.danger, '0%'),
              _legend(c.surfaceElevated, 'Unscheduled'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Future<void> _openHabitEditor({Habit? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final targetCtrl = TextEditingController(text: existing?.targetText ?? '1 time · Daily');
    final reminderCtrl = TextEditingController(text: existing?.reminderTime ?? '');
    var category = existing?.category ?? 'Health';
    var freq = existing?.frequency ?? HabitFrequency.daily;
    var polarity = existing?.polarity ?? HabitPolarity.positive;
    var iconKey = existing?.iconKey ?? 'check';
    final weekdays = <int>{...(existing?.scheduledWeekdays ?? [1, 2, 3, 4, 5, 6, 7])};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  existing == null ? 'Add Habit' : 'Edit Habit',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Habit Name', hintText: 'e.g. Study Civil Engineering'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ['Health', 'Fitness', 'Education', 'Learning', 'Productivity', 'Business', 'Mindfulness', 'Personal']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setSheet(() => category = v ?? category),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<HabitFrequency>(
                        initialValue: freq,
                        decoration: const InputDecoration(labelText: 'Frequency'),
                        items: HabitFrequency.values
                            .map((f) => DropdownMenuItem(value: f, child: Text(f.label)))
                            .toList(),
                        onChanged: (v) => setSheet(() => freq = v ?? freq),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<HabitPolarity>(
                        initialValue: polarity,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: HabitPolarity.values
                            .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                            .toList(),
                        onChanged: (v) => setSheet(() => polarity = v ?? polarity),
                      ),
                    ),
                  ],
                ),
                if (freq == HabitFrequency.custom || freq == HabitFrequency.weekly) ...[
                  const SizedBox(height: 10),
                  const Text('Scheduled Days', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final (num, lbl) in [(1, 'Mon'), (2, 'Tue'), (3, 'Wed'), (4, 'Thu'), (5, 'Fri'), (6, 'Sat'), (7, 'Sun')])
                        FilterChip(
                          label: Text(lbl),
                          selected: weekdays.contains(num),
                          onSelected: (sel) => setSheet(() {
                            if (sel) {
                              weekdays.add(num);
                            } else if (weekdays.length > 1) {
                              weekdays.remove(num);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: targetCtrl,
                  decoration: const InputDecoration(labelText: 'Target', hintText: 'e.g. 3 Litres · Daily'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reminderCtrl,
                  decoration: const InputDecoration(labelText: 'Reminder Time (optional)', hintText: '08:00'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['check', 'water', 'fitness', 'book', 'school', 'moon', 'phone', 'meditation', 'work']
                      .map(
                        (k) => ChoiceChip(
                          label: Icon(habitIconFor(k), size: 18),
                          selected: iconKey == k,
                          onSelected: (_) => setSheet(() => iconKey = k),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  label: existing == null ? 'Create Habit' : 'Save Changes',
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    if (existing == null) {
                      await widget.repo.addHabit(
                        Habit(
                          id: const Uuid().v4(),
                          title: titleCtrl.text.trim(),
                          category: category,
                          frequency: freq,
                          polarity: polarity,
                          scheduledWeekdays: weekdays.toList()..sort(),
                          targetText: targetCtrl.text.trim().isEmpty ? 'Daily' : targetCtrl.text.trim(),
                          reminderTime: reminderCtrl.text.trim(),
                          iconKey: iconKey,
                          createdAt: DateTime.now(),
                        ),
                      );
                    } else {
                      await widget.repo.updateHabit(
                        existing.copyWith(
                          title: titleCtrl.text.trim(),
                          category: category,
                          frequency: freq,
                          polarity: polarity,
                          scheduledWeekdays: weekdays.toList()..sort(),
                          targetText: targetCtrl.text.trim(),
                          reminderTime: reminderCtrl.text.trim(),
                          iconKey: iconKey,
                        ),
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    targetCtrl.dispose();
    reminderCtrl.dispose();
  }
}
