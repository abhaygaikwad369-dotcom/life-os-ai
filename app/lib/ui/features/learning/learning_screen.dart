import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  String _tab = 'Courses'; // Courses | Exams | Career

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final data = widget.repo.data;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning & Career'),
        actions: [
          if (_tab == 'Courses')
            IconButton(
              tooltip: 'Add Civil Engineering Template',
              onPressed: () => _addCivilEngTemplate(),
              icon: const Icon(Icons.engineering_rounded),
            ),
          IconButton(
            tooltip: 'Add Item',
            onPressed: () {
              if (_tab == 'Courses') _addCourse();
              if (_tab == 'Exams') _addMockTest();
              if (_tab == 'Career') _addJobApp();
            },
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Courses', label: Text('Syllabus')),
              ButtonSegment(value: 'Exams', label: Text('Mock Tests')),
              ButtonSegment(value: 'Career', label: Text('Career')),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
          const SizedBox(height: 14),
          if (_tab == 'Courses') _buildCourses(c, data),
          if (_tab == 'Exams') _buildMockTests(c, data),
          if (_tab == 'Career') _buildCareer(c, data),
        ],
      ),
    );
  }

  Widget _buildCourses(LifeOsColors c, LifeOsData data) {
    if (data.courses.isEmpty) {
      return EmptyStateCard(
        icon: Icons.school_rounded,
        title: 'No courses or subjects yet',
        message: 'Add custom subjects, or tap the engineering icon above to add the 6 Civil Engineering syllabus subjects.',
        actionLabel: 'Add Subject',
        onAction: () => _addCourse(),
      );
    }
    return Column(
      children: data.courses.map((course) {
        final pct = course.progressPercent;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: LifeCard(
            onTap: () => _openCourseDetail(course),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(course.title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700, fontSize: 15.5)),
                          Text(
                            '${course.category} · ${course.studyHours.toStringAsFixed(1)}h studied${course.examDate != null ? " · Exam ${DateFormat("d MMM").format(course.examDate!)}" : ""}',
                            style: TextStyle(color: c.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Text('${pct.round()}%', style: TextStyle(color: c.accent, fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0, 1),
                    minHeight: 7,
                    backgroundColor: c.surfaceElevated,
                    color: pct >= 100 ? c.success : c.accent,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMockTests(LifeOsColors c, LifeOsData data) {
    if (data.mockTests.isEmpty) {
      return EmptyStateCard(
        icon: Icons.quiz_outlined,
        title: 'No mock tests recorded',
        message: 'Track test scores by subject to spot weak syllabus areas.',
        actionLabel: 'Log Score',
        onAction: () => _addMockTest(),
      );
    }
    return Column(
      children: data.mockTests.map((t) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LifeCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.subject, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
                      Text(DateFormat('d MMM yyyy').format(t.date), style: TextStyle(color: c.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                Text(
                  '${t.score.toStringAsFixed(0)}/${t.maxScore.toStringAsFixed(0)} (${t.percent.round()}%)',
                  style: TextStyle(color: t.percent >= 75 ? c.success : c.warning, fontWeight: FontWeight.w800),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                  onPressed: () => widget.repo.deleteMockTest(t.id),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCareer(LifeOsColors c, LifeOsData data) {
    if (data.jobApplications.isEmpty) {
      return EmptyStateCard(
        icon: Icons.work_outline_rounded,
        title: 'No job applications tracked',
        message: 'Monitor roles, interview stages, and career notes in one place.',
        actionLabel: 'Add Application',
        onAction: () => _addJobApp(),
      );
    }
    return Column(
      children: data.jobApplications.map((app) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LifeCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${app.role} · ${app.company}', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
                      Text('Applied ${DateFormat("d MMM").format(app.appliedDate)}${app.notes.isNotEmpty ? " · ${app.notes}" : ""}', style: TextStyle(color: c.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                DropdownButton<String>(
                  value: app.status,
                  underline: const SizedBox.shrink(),
                  items: ['Wishlist', 'Applied', 'Interview', 'Offer', 'Rejected']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) widget.repo.updateJobApplication(app.copyWith(status: v));
                  },
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                  onPressed: () => widget.repo.deleteJobApplication(app.id),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _addCivilEngTemplate() async {
    const uuid = Uuid();
    final subjects = [
      'Structural Engineering',
      'Environmental Engineering',
      'Transportation Engineering',
      'Geotechnical Engineering',
      'Surveying',
      'Construction Management',
    ];
    for (final s in subjects) {
      if (!widget.repo.data.courses.any((c) => c.title.toLowerCase() == s.toLowerCase())) {
        await widget.repo.addCourse(
          LearningCourse(id: uuid.v4(), title: s, category: 'Civil Engineering', totalLessons: 10),
        );
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Civil Engineering syllabus subjects added.')),
      );
    }
  }

  Future<void> _openCourseDetail(LearningCourse course) async {
    final topicCtrl = TextEditingController();
    final hrsCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: widget.repo,
        builder: (ctx, _) {
          final current = widget.repo.data.courses.firstWhere(
            (e) => e.id == course.id,
            orElse: () => course,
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
                      Expanded(child: Text(current.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          await widget.repo.deleteCourse(current.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                  Text('Progress: ${current.progressPercent.round()}% · ${current.studyHours.toStringAsFixed(1)}h studied'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hrsCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Log Study Hours'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          final add = double.tryParse(hrsCtrl.text.trim()) ?? 0;
                          if (add > 0) {
                            hrsCtrl.clear();
                            await widget.repo.updateCourse(current.copyWith(studyHours: current.studyHours + add));
                          }
                        },
                        child: const Text('+ Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Syllabus Topics', style: TextStyle(fontWeight: FontWeight.w700)),
                  ...current.syllabusTopics.map(
                    (t) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: t.done,
                      title: Text(t.title),
                      onChanged: (v) {
                        final updated = current.syllabusTopics
                            .map((e) => e.id == t.id ? e.copyWith(done: v ?? false) : e)
                            .toList();
                        widget.repo.updateCourse(current.copyWith(syllabusTopics: updated));
                      },
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: topicCtrl, decoration: const InputDecoration(labelText: 'Add topic'))),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () {
                          if (topicCtrl.text.trim().isEmpty) return;
                          final updated = [
                            ...current.syllabusTopics,
                            SubTask(id: const Uuid().v4(), title: topicCtrl.text.trim()),
                          ];
                          topicCtrl.clear();
                          widget.repo.updateCourse(current.copyWith(syllabusTopics: updated));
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
    topicCtrl.dispose();
    hrsCtrl.dispose();
  }

  Future<void> _addCourse() async {
    final tCtrl = TextEditingController();
    final cCtrl = TextEditingController(text: 'Civil Engineering');
    final lCtrl = TextEditingController(text: '10');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Course / Subject'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Subject Name')),
            const SizedBox(height: 8),
            TextField(controller: cCtrl, decoration: const InputDecoration(labelText: 'Category')),
            const SizedBox(height: 8),
            TextField(controller: lCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Lessons')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (tCtrl.text.trim().isNotEmpty) {
                await widget.repo.addCourse(
                  LearningCourse(
                    id: const Uuid().v4(),
                    title: tCtrl.text.trim(),
                    category: cCtrl.text.trim().isEmpty ? 'General' : cCtrl.text.trim(),
                    totalLessons: (int.tryParse(lCtrl.text) ?? 10).clamp(1, 500),
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    tCtrl.dispose();
    cCtrl.dispose();
    lCtrl.dispose();
  }

  Future<void> _addMockTest() async {
    final sCtrl = TextEditingController();
    final scCtrl = TextEditingController();
    final mCtrl = TextEditingController(text: '100');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Mock Test Score'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: sCtrl, decoration: const InputDecoration(labelText: 'Subject')),
            const SizedBox(height: 8),
            TextField(controller: scCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Score')),
            const SizedBox(height: 8),
            TextField(controller: mCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Score')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final sc = double.tryParse(scCtrl.text) ?? 0;
              final mx = double.tryParse(mCtrl.text) ?? 100;
              if (sCtrl.text.trim().isNotEmpty && mx > 0) {
                await widget.repo.addMockTest(
                  MockTestScore(id: const Uuid().v4(), subject: sCtrl.text.trim(), score: sc, maxScore: mx, date: DateTime.now()),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    sCtrl.dispose();
    scCtrl.dispose();
    mCtrl.dispose();
  }

  Future<void> _addJobApp() async {
    final compCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Job Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: compCtrl, decoration: const InputDecoration(labelText: 'Company')),
            const SizedBox(height: 8),
            TextField(controller: roleCtrl, decoration: const InputDecoration(labelText: 'Role')),
            const SizedBox(height: 8),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Notes')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (compCtrl.text.trim().isNotEmpty && roleCtrl.text.trim().isNotEmpty) {
                await widget.repo.addJobApplication(
                  JobApplication(
                    id: const Uuid().v4(),
                    company: compCtrl.text.trim(),
                    role: roleCtrl.text.trim(),
                    appliedDate: DateTime.now(),
                    notes: noteCtrl.text.trim(),
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    compCtrl.dispose();
    roleCtrl.dispose();
    noteCtrl.dispose();
  }
}
