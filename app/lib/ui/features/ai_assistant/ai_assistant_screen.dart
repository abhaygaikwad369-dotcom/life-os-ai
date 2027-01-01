import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _inputCtrl = TextEditingController();
  String? _activeConvId;

  @override
  void initState() {
    super.initState();
    widget.repo.refreshAiStatus();
    if (widget.repo.data.conversations.isNotEmpty) {
      _activeConvId = widget.repo.data.conversations.first.id;
    }
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _inputCtrl.clear();
    if (_activeConvId == null || !widget.repo.data.conversations.any((e) => e.id == _activeConvId)) {
      _activeConvId = await widget.repo.createConversation();
    }
    await widget.repo.sendAiPrompt(_activeConvId!, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final status = widget.repo.aiStatus;
    final state = status?.state ?? 'unconfigured';
    final isVerified = state == 'verified';
    final isKeyPresentUnverified = state == 'configured_unverified';
    final bannerColor = isVerified
        ? c.success
        : (isKeyPresentUnverified ? c.info : c.warning);
    final bannerTitle = isVerified
        ? 'Gemini Connected & Verified'
        : isKeyPresentUnverified
            ? 'Key Present — Not Yet Verified'
            : 'AI Provider Not Configured';
    final bannerMsg = (status?.message.isNotEmpty == true)
        ? status!.message
        : LifeOsRepository.aiUnconfiguredMessage;
    final convs = widget.repo.data.conversations;
    final active = convs.cast<AiConversation?>().firstWhere(
          (e) => e?.id == _activeConvId,
          orElse: () => convs.isNotEmpty ? convs.first : null,
        );

    final quickPrompts = [
      'Analyse my last 7 days',
      'Plan my entire week',
      'Show my incomplete goals',
      'Suggest a study timetable',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
        actions: [
          IconButton(
            tooltip: 'New Conversation',
            onPressed: () async {
              final id = await widget.repo.createConversation();
              setState(() => _activeConvId = id);
            },
            icon: const Icon(Icons.add_comment_outlined),
          ),
          IconButton(
            tooltip: 'Retry Connection',
            onPressed: () => widget.repo.refreshAiStatus(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'History',
            onPressed: () => _showHistorySheet(convs),
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: LifeCard(
              padding: const EdgeInsets.all(12),
              borderColor: bannerColor.withValues(alpha: 0.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isVerified
                        ? Icons.verified_rounded
                        : isKeyPresentUnverified
                            ? Icons.pending_outlined
                            : Icons.key_off_rounded,
                    color: bannerColor,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bannerTitle,
                          style: TextStyle(
                            color: bannerColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          bannerMsg,
                          style: TextStyle(color: c.textSecondary, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => isKeyPresentUnverified
                        ? widget.repo.verifyAiConnection()
                        : widget.repo.refreshAiStatus(),
                    child: Text(isKeyPresentUnverified ? 'Verify' : 'Retry Connection'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: (active == null || active.messages.isEmpty)
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Center(
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [c.accent, c.accentSecondary]),
                            boxShadow: [
                              BoxShadow(color: c.accent.withValues(alpha: 0.35), blurRadius: 24),
                            ],
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 38),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Hello ${widget.repo.user!.name.split(" ").first}!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textPrimary, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ask questions about your authorized data, or view a deterministic calculated summary below.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: quickPrompts
                            .map(
                              (q) => ActionChip(
                                avatar: Icon(Icons.bolt_rounded, size: 16, color: c.accent),
                                label: Text(q),
                                onPressed: () => _send(q),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 20),
                      LifeCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Deterministic Recorded Data Summary',
                              style: TextStyle(color: c.accentSecondary, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.repo.generateRecordedStatsSummary(),
                              style: TextStyle(color: c.textSecondary, fontSize: 12.5, height: 1.45),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: active.messages.length,
                    itemBuilder: (_, idx) {
                      final m = active.messages[idx];
                      final isUser = m.role == 'user';
                      return Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(13),
                          constraints: const BoxConstraints(maxWidth: 420),
                          decoration: BoxDecoration(
                            color: isUser
                                ? c.accent
                                : m.isError
                                    ? c.warning.withValues(alpha: 0.14)
                                    : c.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isUser
                                  ? c.accent
                                  : m.isError
                                      ? c.warning.withValues(alpha: 0.5)
                                      : c.border,
                            ),
                          ),
                          child: Text(
                            m.content,
                            style: TextStyle(
                              color: isUser ? Colors.white : (m.isError ? c.warning : c.textPrimary),
                              fontSize: 13.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      onSubmitted: _send,
                      decoration: const InputDecoration(
                        hintText: 'Ask anything about your recorded life data...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: c.accent),
                    onPressed: widget.repo.aiLoading ? null : () => _send(_inputCtrl.text),
                    icon: widget.repo.aiLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showHistorySheet(List<AiConversation> convs) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Conversation History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (convs.isEmpty)
              const Text('No saved conversations yet.')
            else
              ...convs.map(
                (conv) => ListTile(
                  title: Text(conv.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${conv.messages.length} message(s)'),
                  onTap: () {
                    setState(() => _activeConvId = conv.id);
                    Navigator.pop(ctx);
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      await widget.repo.deleteConversation(conv.id);
                      if (_activeConvId == conv.id) setState(() => _activeConvId = null);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
