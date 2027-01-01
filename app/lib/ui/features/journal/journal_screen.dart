import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  String _filter = 'All';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final notes = widget.repo.data.notes.where((n) {
      final matchesFilter = _filter == 'All' ||
          (_filter == 'Favorites' && n.isFavorite) ||
          n.type.label == _filter;
      final q = _query.trim().toLowerCase();
      final matchesQ = q.isEmpty ||
          n.title.toLowerCase().contains(q) ||
          n.content.toLowerCase().contains(q) ||
          n.tags.any((t) => t.toLowerCase().contains(q));
      return matchesFilter && matchesQ;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal & Notes'),
        actions: [
          IconButton(
            tooltip: 'New Note',
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search notes, reflections, tags...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Favorites', ...NoteType.values.map((t) => t.label)]
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (notes.isEmpty)
            EmptyStateCard(
              icon: Icons.edit_note_rounded,
              title: 'No notes found',
              message: 'Capture daily reflections, ideas, weekly reviews, and quick notes.',
              actionLabel: 'Write Note',
              onAction: () => _openEditor(),
            )
          else
            ...notes.map(
              (n) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LifeCard(
                  onTap: () => _openEditor(existing: n),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusPill(label: n.type.label, color: c.accent),
                          const Spacer(),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              n.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                              color: n.isFavorite ? c.warning : c.textMuted,
                            ),
                            onPressed: () => widget.repo.updateNote(n.copyWith(isFavorite: !n.isFavorite)),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                            onPressed: () => widget.repo.deleteNote(n.id),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(n.title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700, fontSize: 15.5)),
                      const SizedBox(height: 4),
                      Text(n.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textSecondary, height: 1.35)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(DateFormat('d MMM yyyy · h:mm a').format(n.updatedAt), style: TextStyle(color: c.textMuted, fontSize: 11)),
                          const Spacer(),
                          ...n.tags.take(3).map(
                            (tag) => Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Text('#$tag', style: TextStyle(color: c.accentSecondary, fontSize: 11)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        backgroundColor: c.accent,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Future<void> _openEditor({JournalNote? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.content ?? '');
    final tagsCtrl = TextEditingController(text: existing?.tags.join(', ') ?? '');
    var type = existing?.type ?? NoteType.dailyJournal;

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
                Text(existing == null ? 'New Entry' : 'Edit Entry', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                DropdownButtonFormField<NoteType>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: NoteType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.label))).toList(),
                  onChanged: (v) => setSheet(() => type = v ?? type),
                ),
                const SizedBox(height: 10),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                const SizedBox(height: 10),
                TextField(controller: bodyCtrl, maxLines: 6, decoration: const InputDecoration(labelText: 'Content')),
                const SizedBox(height: 10),
                TextField(controller: tagsCtrl, decoration: const InputDecoration(labelText: 'Tags (comma separated)')),
                const SizedBox(height: 14),
                GradientButton(
                  label: existing == null ? 'Save Entry' : 'Update Entry',
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty && bodyCtrl.text.trim().isEmpty) return;
                    final tags = tagsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                    final now = DateTime.now();
                    if (existing == null) {
                      await widget.repo.addNote(
                        JournalNote(
                          id: const Uuid().v4(),
                          title: titleCtrl.text.trim().isEmpty ? type.label : titleCtrl.text.trim(),
                          content: bodyCtrl.text.trim(),
                          type: type,
                          tags: tags,
                          createdAt: now,
                          updatedAt: now,
                        ),
                      );
                    } else {
                      await widget.repo.updateNote(
                        existing.copyWith(
                          title: titleCtrl.text.trim(),
                          content: bodyCtrl.text.trim(),
                          type: type,
                          tags: tags,
                          updatedAt: now,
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
    bodyCtrl.dispose();
    tagsCtrl.dispose();
  }
}
