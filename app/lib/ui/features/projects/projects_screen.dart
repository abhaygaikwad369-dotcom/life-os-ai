import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../../domain/use_cases/calculations.dart';
import '../../core/widgets.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String _view = 'List'; // List | Kanban | Calendar

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final projects = widget.repo.data.projects;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Projects'),
        actions: [
          IconButton(
            tooltip: 'New Project',
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'List', label: Text('List')),
                ButtonSegment(value: 'Kanban', label: Text('Kanban')),
                ButtonSegment(value: 'Calendar', label: Text('Deadlines')),
              ],
              selected: {_view},
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: projects.isEmpty
                  ? Center(
                      child: EmptyStateCard(
                        icon: Icons.workspaces_rounded,
                        title: 'No projects yet',
                        message: 'Organize multi-step projects with milestones, budgets, and Kanban tracking.',
                        actionLabel: 'Create Project',
                        onAction: () => _openEditor(),
                      ),
                    )
                  : switch (_view) {
                      'Kanban' => _buildKanban(c, projects),
                      'Calendar' => _buildDeadlines(c, projects),
                      _ => _buildList(c, projects),
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(LifeOsColors c, List<ProjectItem> projects) {
    final curr = widget.repo.user?.currencySymbol ?? '₹';
    return ListView.builder(
      itemCount: projects.length,
      itemBuilder: (_, idx) {
        final p = projects[idx];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: LifeCard(
            onTap: () => _openDetail(p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(p.name, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700, fontSize: 16))),
                    StatusPill(label: p.status.label, color: p.status == ProjectStatus.completed ? c.success : c.accent),
                  ],
                ),
                if (p.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(p.description, style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
                ],
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (p.progressPercent / 100).clamp(0, 1),
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: c.surfaceElevated,
                  color: c.success,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${p.progressPercent.round()}% · Budget ${ReportBuilder.formatInr(p.budget, symbol: curr)}',
                      style: TextStyle(color: c.textMuted, fontSize: 12),
                    ),
                    PriorityBadge(priority: p.priority),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildKanban(LifeOsColors c, List<ProjectItem> projects) {
    final cols = [ProjectStatus.planning, ProjectStatus.active, ProjectStatus.review, ProjectStatus.completed];
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: cols.length,
      itemBuilder: (_, idx) {
        final st = cols[idx];
        final items = projects.where((p) => p.status == st).toList();
        return Container(
          width: 260,
          margin: const EdgeInsets.only(right: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${st.label} (${items.length})', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: items
                      .map(
                        (p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: LifeCard(
                            padding: const EdgeInsets.all(12),
                            onTap: () => _openDetail(p),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 6),
                                Text('${p.progressPercent.round()}% complete', style: TextStyle(color: c.textMuted, fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeadlines(LifeOsColors c, List<ProjectItem> projects) {
    final sorted = [...projects]
      ..sort((a, b) => (a.endDate ?? DateTime(2099)).compareTo(b.endDate ?? DateTime(2099)));
    return ListView(
      children: sorted
          .map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LifeCard(
                onTap: () => _openDetail(p),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(p.name, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700))),
                    Text(
                      p.endDate == null ? 'No deadline' : DateFormat('d MMM yyyy').format(p.endDate!),
                      style: TextStyle(color: c.accent, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Future<void> _openDetail(ProjectItem p) async {
    final msCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: widget.repo,
        builder: (ctx, _) {
          final current = widget.repo.data.projects.firstWhere((e) => e.id == p.id, orElse: () => p);
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(current.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          await widget.repo.deleteProject(current.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: ProjectStatus.values
                        .map(
                          (st) => ChoiceChip(
                            label: Text(st.label),
                            selected: current.status == st,
                            onSelected: (_) => widget.repo.updateProject(current.copyWith(status: st)),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Milestones', style: TextStyle(fontWeight: FontWeight.w700)),
                  ...current.milestones.map(
                    (m) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: m.completed,
                      title: Text(m.title),
                      onChanged: (v) {
                        final updated = current.milestones
                            .map((e) => e.id == m.id ? e.copyWith(completed: v ?? false) : e)
                            .toList();
                        widget.repo.updateProject(current.copyWith(milestones: updated));
                      },
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: msCtrl, decoration: const InputDecoration(labelText: 'Add milestone'))),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () {
                          if (msCtrl.text.trim().isEmpty) return;
                          final updated = [
                            ...current.milestones,
                            GoalMilestone(id: const Uuid().v4(), title: msCtrl.text.trim()),
                          ];
                          msCtrl.clear();
                          widget.repo.updateProject(current.copyWith(milestones: updated));
                        },
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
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

  Future<void> _openEditor() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final budgetCtrl = TextEditingController(text: '0');
    var priority = PriorityLevel.medium;
    var deadline = DateTime.now().add(const Duration(days: 30));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('New Project'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Project Name')),
                const SizedBox(height: 8),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 8),
                TextField(controller: budgetCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Budget (₹)')),
                const SizedBox(height: 8),
                DropdownButtonFormField<PriorityLevel>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: PriorityLevel.values.map((p) => DropdownMenuItem(value: p, child: Text(p.label))).toList(),
                  onChanged: (v) => setD(() => priority = v ?? priority),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: deadline,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2035),
                    );
                    if (d != null) setD(() => deadline = d);
                  },
                  child: Text('Deadline: ${DateFormat("d MMM yyyy").format(deadline)}'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isNotEmpty) {
                  await widget.repo.addProject(
                    ProjectItem(
                      id: const Uuid().v4(),
                      name: nameCtrl.text.trim(),
                      description: descCtrl.text.trim(),
                      startDate: DateTime.now(),
                      endDate: deadline,
                      priority: priority,
                      budget: double.tryParse(budgetCtrl.text) ?? 0,
                    ),
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    descCtrl.dispose();
    budgetCtrl.dispose();
  }
}
