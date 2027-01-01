import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  String _mode = 'Daily'; // Daily | Weekly | Monthly | Yearly
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planner'),
        actions: [
          IconButton(
            tooltip: 'Add Task',
            onPressed: () => _openTaskEditor(),
            icon: const Icon(Icons.add_task_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Daily', label: Text('Daily')),
              ButtonSegment(value: 'Weekly', label: Text('Weekly')),
              ButtonSegment(value: 'Monthly', label: Text('Monthly')),
              ButtonSegment(value: 'Yearly', label: Text('Yearly')),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 14),
          if (_mode == 'Daily') _buildDaily(c),
          if (_mode == 'Weekly') _buildWeekly(c),
          if (_mode == 'Monthly') _buildMonthly(c),
          if (_mode == 'Yearly') _buildYearly(c),
        ],
      ),
      floatingActionButton: _mode == 'Yearly'
          ? null
          : FloatingActionButton(
              onPressed: () => _openTaskEditor(),
              backgroundColor: c.accent,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add_rounded),
            ),
    );
  }

  Widget _buildDaily(LifeOsColors c) {
    final key = dateKey(_selectedDay);
    final tasks = widget.repo.data.tasks.where((t) {
      if (t.dueDate == null) return dateKey(DateTime.now()) == key;
      return dateKey(t.dueDate!) == key || (t.isOverdue && key == dateKey(DateTime.now()));
    }).toList();
    tasks.sort((a, b) => (a.startHour ?? 24).compareTo(b.startHour ?? 24));
    final top3 = tasks.where((t) => t.isTopPriority && !t.completed).take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LifeCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() => _selectedDay = _selectedDay.subtract(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                DateFormat('EEE, d MMM yyyy').format(_selectedDay),
                style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700, fontSize: 15),
              ),
              IconButton(
                onPressed: () => setState(() => _selectedDay = _selectedDay.add(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        if (top3.isNotEmpty) ...[
          const SizedBox(height: 12),
          LifeCard(
            borderColor: c.accent.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Top Priorities', style: TextStyle(color: c.accent, fontWeight: FontWeight.w800, fontSize: 13.5)),
                const SizedBox(height: 8),
                ...top3.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• ${t.title} (${t.estimatedMinutes}m)', style: TextStyle(color: c.textPrimary)),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (tasks.isEmpty)
          EmptyStateCard(
            icon: Icons.event_note_rounded,
            title: 'Nothing scheduled for this day',
            message: 'Add tasks, time blocks, and priorities to plan your day.',
            actionLabel: 'Add Task',
            onAction: () => _openTaskEditor(),
          )
        else
          ...tasks.map((t) => _taskCard(c, t)),
      ],
    );
  }

  Widget _buildWeekly(LifeOsColors c) {
    final start = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day)
        .subtract(Duration(days: _selectedDay.weekday - 1));
    final days = List.generate(7, (i) => start.add(Duration(days: i)));
    return Column(
      children: days.map((d) {
        final key = dateKey(d);
        final list = widget.repo.data.tasks.where((t) => t.dueDate != null && dateKey(t.dueDate!) == key).toList();
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: LifeCard(
            onTap: () => setState(() {
              _selectedDay = d;
              _mode = 'Daily';
            }),
            child: Row(
              children: [
                SizedBox(
                  width: 68,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(DateFormat('EEE').format(d), style: TextStyle(color: c.accent, fontWeight: FontWeight.w700)),
                      Text(DateFormat('d MMM').format(d), style: TextStyle(color: c.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? Text('No tasks scheduled', style: TextStyle(color: c.textMuted, fontSize: 12.5))
                      : Text(
                          '${list.where((t) => t.completed).length}/${list.length} completed · ${list.fold<int>(0, (s, t) => s + t.estimatedMinutes)} min planned',
                          style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMonthly(LifeOsColors c) {
    final now = DateTime.now();
    final goals = widget.repo.data.goals
        .where((g) => g.deadline.year == now.year && g.deadline.month == now.month)
        .toList();
    final monthTasks = widget.repo.data.tasks
        .where((t) => t.dueDate != null && t.dueDate!.year == now.year && t.dueDate!.month == now.month)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LifeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(DateFormat('MMMM yyyy').format(now), style: TextStyle(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                '${monthTasks.where((t) => t.completed).length}/${monthTasks.length} scheduled tasks completed · ${goals.length} goal deadline(s) this month',
                style: TextStyle(color: c.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (goals.isNotEmpty) ...[
          const SectionHeader(title: 'Monthly Goal Deadlines'),
          const SizedBox(height: 8),
          ...goals.map(
            (g) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LifeCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(g.title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600))),
                    Text('${g.progressPercent.round()}%', style: TextStyle(color: c.accent, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        const SectionHeader(title: 'All Scheduled Tasks This Month'),
        const SizedBox(height: 8),
        if (monthTasks.isEmpty)
          Text('No tasks scheduled for this month yet.', style: TextStyle(color: c.textMuted))
        else
          ...monthTasks.map((t) => _taskCard(c, t)),
      ],
    );
  }

  Widget _buildYearly(LifeOsColors c) {
    final v = widget.repo.data.yearlyVision;
    final yearlyGoals = widget.repo.data.goals.where((g) => g.horizon == GoalHorizon.yearly).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LifeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${v.year} Annual Vision', style: TextStyle(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editYearlyVision(v),
                  ),
                ],
              ),
              Text(
                v.visionStatement.isEmpty ? 'Tap edit to define your annual vision statement.' : v.visionStatement,
                style: TextStyle(color: c.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 10),
              if (v.careerTarget.isNotEmpty) Text('Career: ${v.careerTarget}', style: TextStyle(color: c.textPrimary, fontSize: 13)),
              if (v.financialTarget.isNotEmpty) Text('Finance: ${v.financialTarget}', style: TextStyle(color: c.textPrimary, fontSize: 13)),
              if (v.personalTarget.isNotEmpty) Text('Personal: ${v.personalTarget}', style: TextStyle(color: c.textPrimary, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LifeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Quarterly Milestones', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 8),
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusPill(label: 'Q${i + 1}', color: c.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          i < v.quarterlyMilestones.length && v.quarterlyMilestones[i].isNotEmpty
                              ? v.quarterlyMilestones[i]
                              : 'Not defined yet',
                          style: TextStyle(color: c.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionHeader(title: 'Yearly Goals (${yearlyGoals.length})'),
        const SizedBox(height: 8),
        ...yearlyGoals.map(
          (g) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LifeCard(
              child: Row(
                children: [
                  Expanded(child: Text(g.title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600))),
                  Text('${g.progressPercent.round()}%', style: TextStyle(color: c.success, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _taskCard(LifeOsColors c, TaskItem t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LifeCard(
        padding: const EdgeInsets.all(12),
        onTap: () => _openTaskEditor(existing: t),
        child: Row(
          children: [
            Checkbox(
              value: t.completed,
              onChanged: (val) => widget.repo.updateTask(
                t.copyWith(completed: val ?? false, completedAt: val == true ? DateTime.now() : null),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.title,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
                      decoration: t.completed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    '${t.startHour != null ? "${t.startHour.toString().padLeft(2, "0")}:00 · " : ""}${t.estimatedMinutes} min${t.recurring != "None" ? " · ${t.recurring}" : ""}${t.isOverdue ? " · Overdue" : ""}',
                    style: TextStyle(color: t.isOverdue ? c.danger : c.textMuted, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            PriorityBadge(priority: t.priority),
            IconButton(
              icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
              onPressed: () => widget.repo.deleteTask(t.id),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openTaskEditor({TaskItem? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final estCtrl = TextEditingController(text: (existing?.estimatedMinutes ?? 30).toString());
    final hourCtrl = TextEditingController(text: existing?.startHour?.toString() ?? '');
    var priority = existing?.priority ?? PriorityLevel.medium;
    var isTop = existing?.isTopPriority ?? false;
    var recurring = existing?.recurring ?? 'None';
    var due = existing?.dueDate ?? _selectedDay;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(existing == null ? 'Add Task' : 'Edit Task', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Task Title')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: estCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Est. minutes'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: hourCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Start hour (0–23)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<PriorityLevel>(
                        initialValue: priority,
                        decoration: const InputDecoration(labelText: 'Priority'),
                        items: PriorityLevel.values.map((p) => DropdownMenuItem(value: p, child: Text(p.label))).toList(),
                        onChanged: (v) => setSheet(() => priority = v ?? priority),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: recurring,
                        decoration: const InputDecoration(labelText: 'Recurring'),
                        items: ['None', 'Daily', 'Weekly', 'Monthly']
                            .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                            .toList(),
                        onChanged: (v) => setSheet(() => recurring = v ?? 'None'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Mark as Top Priority"),
                  value: isTop,
                  onChanged: (v) => setSheet(() => isTop = v),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: due,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) setSheet(() => due = picked);
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text('Due: ${DateFormat("d MMM yyyy").format(due)}'),
                ),
                const SizedBox(height: 14),
                GradientButton(
                  label: existing == null ? 'Create Task' : 'Save Changes',
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    final est = int.tryParse(estCtrl.text.trim()) ?? 30;
                    final hr = int.tryParse(hourCtrl.text.trim());
                    final validHr = (hr != null && hr >= 0 && hr <= 23) ? hr : null;
                    if (existing == null) {
                      await widget.repo.addTask(
                        TaskItem(
                          id: const Uuid().v4(),
                          title: titleCtrl.text.trim(),
                          dueDate: due,
                          startHour: validHr,
                          estimatedMinutes: est.clamp(5, 600),
                          priority: priority,
                          isTopPriority: isTop,
                          recurring: recurring,
                        ),
                      );
                    } else {
                      await widget.repo.updateTask(
                        existing.copyWith(
                          title: titleCtrl.text.trim(),
                          dueDate: due,
                          startHour: validHr,
                          estimatedMinutes: est.clamp(5, 600),
                          priority: priority,
                          isTopPriority: isTop,
                          recurring: recurring,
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
    estCtrl.dispose();
    hourCtrl.dispose();
  }

  Future<void> _editYearlyVision(YearlyVision v) async {
    final visionCtrl = TextEditingController(text: v.visionStatement);
    final careerCtrl = TextEditingController(text: v.careerTarget);
    final finCtrl = TextEditingController(text: v.financialTarget);
    final perCtrl = TextEditingController(text: v.personalTarget);
    final qCtrls = List.generate(
      4,
      (i) => TextEditingController(text: i < v.quarterlyMilestones.length ? v.quarterlyMilestones[i] : ''),
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${v.year} Vision'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: visionCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Annual Vision')),
              const SizedBox(height: 8),
              TextField(controller: careerCtrl, decoration: const InputDecoration(labelText: 'Career Target')),
              const SizedBox(height: 8),
              TextField(controller: finCtrl, decoration: const InputDecoration(labelText: 'Financial Target')),
              const SizedBox(height: 8),
              TextField(controller: perCtrl, decoration: const InputDecoration(labelText: 'Personal Target')),
              for (var i = 0; i < 4; i++) ...[
                const SizedBox(height: 8),
                TextField(controller: qCtrls[i], decoration: InputDecoration(labelText: 'Q${i + 1} Milestone')),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await widget.repo.setYearlyVision(
                YearlyVision(
                  year: v.year,
                  visionStatement: visionCtrl.text.trim(),
                  careerTarget: careerCtrl.text.trim(),
                  financialTarget: finCtrl.text.trim(),
                  personalTarget: perCtrl.text.trim(),
                  quarterlyMilestones: qCtrls.map((c) => c.text.trim()).toList(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    visionCtrl.dispose();
    careerCtrl.dispose();
    finCtrl.dispose();
    perCtrl.dispose();
    for (final c in qCtrls) {
      c.dispose();
    }
  }
}
