import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  String _statusFilter = 'All'; // All | Active | Completed | Archived

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final goals = widget.repo.data.goals.where((g) {
      return switch (_statusFilter) {
        'Active' => g.status == GoalStatus.active,
        'Completed' => g.status == GoalStatus.completed,
        'Archived' => g.status == GoalStatus.archived,
        _ => g.status != GoalStatus.archived,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Goals'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: c.accent),
              onPressed: () => _openGoalEditor(),
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              tooltip: 'Add Goal',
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
              children: ['All', 'Active', 'Completed', 'Archived']
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: _statusFilter == f,
                        onSelected: (_) => setState(() => _statusFilter = f),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (goals.isEmpty)
            EmptyStateCard(
              icon: Icons.track_changes_rounded,
              title: 'No goals yet',
              message: 'Create measurable daily, weekly, monthly, quarterly, or yearly goals with milestones.',
              actionLabel: 'Create Goal',
              onAction: () => _openGoalEditor(),
            )
          else
            ...goals.map((g) => _buildGoalCard(c, g)),
        ],
      ),
    );
  }

  Widget _buildGoalCard(LifeOsColors c, Goal g) {
    final pct = g.progressPercent;
    final barColor = pct >= 100
        ? c.success
        : pct >= 60
            ? c.accentSecondary
            : c.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LifeCard(
        onTap: () => _openGoalDetail(g),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.title,
                        style: TextStyle(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${g.category.label} · ${g.horizon.label} · Due ${DateFormat("d MMM yyyy").format(g.deadline)}',
                        style: TextStyle(color: c.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${pct.round()}%',
                  style: TextStyle(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            if (g.overachievementPercent > 0) ...[
              const SizedBox(height: 6),
              StatusPill(
                icon: Icons.trending_up_rounded,
                label: 'Overachieved +${g.overachievementPercent.round()}%',
                color: c.success,
              ),
            ],
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: pct / 100,
                minHeight: 8,
                backgroundColor: c.surfaceElevated,
                color: barColor,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  g.isBinary
                      ? '${g.milestones.where((m) => m.completed).length}/${g.milestones.length} milestones'
                      : '${g.currentValue.toStringAsFixed(g.currentValue % 1 == 0 ? 0 : 1)} / ${g.targetValue.toStringAsFixed(g.targetValue % 1 == 0 ? 0 : 1)} ${g.unit}',
                  style: TextStyle(color: c.textSecondary, fontSize: 12),
                ),
                Row(
                  children: [
                    PriorityBadge(priority: g.priority),
                    const SizedBox(width: 8),
                    if (!g.isBinary && g.status == GoalStatus.active)
                      InkWell(
                        onTap: () => _quickUpdateProgress(g),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text(
                            'Update',
                            style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _quickUpdateProgress(Goal g) async {
    final ctrl = TextEditingController(text: g.currentValue.toString());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update "${g.title}"'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Current Value (${g.unit})',
            helperText: 'Target: ${g.targetValue} ${g.unit} (standard report capped at 100%)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final val = double.tryParse(ctrl.text.trim());
              if (val != null && val >= 0) {
                final newStatus = val >= g.targetValue ? GoalStatus.completed : GoalStatus.active;
                await widget.repo.updateGoal(g.copyWith(currentValue: val, status: newStatus));
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _openGoalDetail(Goal goal) async {
    final msCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: widget.repo,
        builder: (ctx, _) {
          final current = widget.repo.data.goals.firstWhere(
            (e) => e.id == goal.id,
            orElse: () => goal,
          );
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(current.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openGoalEditor(existing: current);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          await widget.repo.deleteGoal(current.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                  if (current.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(current.description),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Progress: ${current.progressPercent.toStringAsFixed(1)}%'),
                      if (current.overachievementPercent > 0)
                        Text('Overachievement: +${current.overachievementPercent.toStringAsFixed(1)}%'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Milestones', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  ...current.milestones.map(
                    (m) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: m.completed,
                      title: Text(
                        m.title,
                        style: TextStyle(
                          decoration: m.completed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      onChanged: (val) async {
                        final updatedMs = current.milestones
                            .map((e) => e.id == m.id ? e.copyWith(completed: val ?? false) : e)
                            .toList();
                        await widget.repo.updateGoal(current.copyWith(milestones: updatedMs));
                      },
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: msCtrl,
                          decoration: const InputDecoration(labelText: 'Add milestone'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () async {
                          if (msCtrl.text.trim().isEmpty) return;
                          final updatedMs = [
                            ...current.milestones,
                            GoalMilestone(id: const Uuid().v4(), title: msCtrl.text.trim()),
                          ];
                          msCtrl.clear();
                          await widget.repo.updateGoal(current.copyWith(milestones: updatedMs));
                        },
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    children: GoalStatus.values
                        .map(
                          (s) => ChoiceChip(
                            label: Text(s.label),
                            selected: current.status == s,
                            onSelected: (_) => widget.repo.updateGoal(current.copyWith(status: s)),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    msCtrl.dispose();
  }

  Future<void> _openGoalEditor({Goal? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final targetCtrl = TextEditingController(text: (existing?.targetValue ?? 100).toString());
    final currentCtrl = TextEditingController(text: (existing?.currentValue ?? 0).toString());
    final unitCtrl = TextEditingController(text: existing?.unit ?? '%');
    var cat = existing?.category ?? GoalCategory.education;
    var horizon = existing?.horizon ?? GoalHorizon.quarterly;
    var priority = existing?.priority ?? PriorityLevel.medium;
    var isBinary = existing?.isBinary ?? false;
    var deadline = existing?.deadline ?? DateTime.now().add(const Duration(days: 90));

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
                Text(existing == null ? 'Add Goal' : 'Edit Goal', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Goal Title', hintText: 'e.g. Learn Python Programming'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<GoalCategory>(
                        initialValue: cat,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: GoalCategory.values.map((e) => DropdownMenuItem(value: e, child: Text(e.label))).toList(),
                        onChanged: (v) => setSheet(() => cat = v ?? cat),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<GoalHorizon>(
                        initialValue: horizon,
                        decoration: const InputDecoration(labelText: 'Horizon'),
                        items: GoalHorizon.values.map((e) => DropdownMenuItem(value: e, child: Text(e.label))).toList(),
                        onChanged: (v) => setSheet(() => horizon = v ?? horizon),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<PriorityLevel>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: PriorityLevel.values.map((e) => DropdownMenuItem(value: e, child: Text(e.label))).toList(),
                  onChanged: (v) => setSheet(() => priority = v ?? priority),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Milestone-based (binary) goal'),
                  value: isBinary,
                  onChanged: (v) => setSheet(() => isBinary = v),
                ),
                if (!isBinary)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: currentCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Current'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: targetCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Target'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: unitCtrl,
                          decoration: const InputDecoration(labelText: 'Unit'),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: deadline,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) setSheet(() => deadline = picked);
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text('Deadline: ${DateFormat("d MMM yyyy").format(deadline)}'),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  label: existing == null ? 'Create Goal' : 'Save Changes',
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    final tgt = double.tryParse(targetCtrl.text.trim()) ?? 100;
                    final curr = double.tryParse(currentCtrl.text.trim()) ?? 0;
                    if (existing == null) {
                      await widget.repo.addGoal(
                        Goal(
                          id: const Uuid().v4(),
                          title: titleCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          category: cat,
                          horizon: horizon,
                          startDate: DateTime.now(),
                          deadline: deadline,
                          priority: priority,
                          targetValue: tgt <= 0 ? 100 : tgt,
                          currentValue: curr < 0 ? 0 : curr,
                          unit: unitCtrl.text.trim().isEmpty ? '%' : unitCtrl.text.trim(),
                          isBinary: isBinary,
                        ),
                      );
                    } else {
                      await widget.repo.updateGoal(
                        existing.copyWith(
                          title: titleCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          category: cat,
                          horizon: horizon,
                          deadline: deadline,
                          priority: priority,
                          targetValue: tgt <= 0 ? existing.targetValue : tgt,
                          currentValue: curr < 0 ? 0 : curr,
                          unit: unitCtrl.text.trim().isEmpty ? existing.unit : unitCtrl.text.trim(),
                          isBinary: isBinary,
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
    descCtrl.dispose();
    targetCtrl.dispose();
    currentCtrl.dispose();
    unitCtrl.dispose();
  }
}
