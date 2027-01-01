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
  final _scrollCtrl = ScrollController();
  String? _activeConvId;
  String? _selectedOfflineTopic;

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
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _inputCtrl.clear();
    if (_activeConvId == null || !widget.repo.data.conversations.any((e) => e.id == _activeConvId)) {
      _activeConvId = await widget.repo.createConversation();
    }
    await widget.repo.sendAiPrompt(_activeConvId!, trimmed);
    _scrollToBottom();
  }

  Future<void> _openServerSettingsDialog() async {
    final urlCtrl = TextEditingController(text: widget.repo.apiBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Connect AI Backend'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the HTTPS URL of your deployed LIFE OS AI Node.js backend (where GEMINI_API_KEY is stored securely on the server). Never put API keys in the app.',
                style: TextStyle(fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlCtrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Backend API Base URL',
                  hintText: 'https://your-service.run.app',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Note: Live Gemini chat also requires signing in with a Cloud API account (Profile → Log Out → Sign In → Cloud API).',
                style: TextStyle(fontSize: 11.5),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final raw = urlCtrl.text.trim();
              if (raw.isNotEmpty && !raw.startsWith('https://') && !raw.startsWith('http://')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid URL starting with https://')),
                );
                return;
              }
              await widget.repo.updateApiBaseUrl(raw);
              await widget.repo.refreshAiStatus();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save & Check'),
          ),
        ],
      ),
    );
    urlCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final status = widget.repo.aiStatus;
    final state = status?.state ?? (widget.repo.isBackendConfigured ? 'unconfigured' : 'backend_missing');
    final isVerified = state == 'verified';
    final isKeyPresentUnverified = state == 'configured_unverified';
    final isBackendMissing = state == 'backend_missing';
    final isError = state == 'error';
    final needsCloudLogin =
        widget.repo.isBackendConfigured && !widget.repo.isCloudAuthenticated && (isVerified || isKeyPresentUnverified);

    final bannerColor = isVerified
        ? c.success
        : isKeyPresentUnverified
            ? c.info
            : isError
                ? c.danger
                : c.warning;
    final bannerIcon = isVerified
        ? Icons.verified_rounded
        : isKeyPresentUnverified
            ? Icons.pending_outlined
            : isBackendMissing
                ? Icons.cloud_off_rounded
                : isError
                    ? Icons.error_outline_rounded
                    : Icons.key_off_rounded;
    final bannerTitle = isVerified
        ? 'Gemini Connected & Verified · ${status?.model ?? 'gemini-2.5-flash'}'
        : isKeyPresentUnverified
            ? 'Key Present — Verify Connection'
            : isBackendMissing
                ? 'Backend Server Not Connected'
                : isError
                    ? 'Cannot Reach AI Backend'
                    : 'AI Provider Not Configured';
    final bannerMsg = (status?.message.isNotEmpty == true)
        ? status!.message
        : LifeOsRepository.aiUnconfiguredMessage;

    final convs = widget.repo.data.conversations;
    final active = convs.cast<AiConversation?>().firstWhere(
          (e) => e?.id == _activeConvId,
          orElse: () => convs.isNotEmpty ? convs.first : null,
        );

    final firstName = widget.repo.user?.name.trim().split(' ').first ?? 'there';
    final quickPrompts = [
      'Analyse my last 7 days',
      'Plan my entire week',
      'Show my incomplete goals',
      'Suggest a study timetable',
    ];
    final offlineTopics = [
      ('week', '7-Day Summary'),
      ('priorities', 'Today\'s Priorities'),
      ('goals', 'Incomplete Goals'),
      ('study', 'Study & Focus'),
      ('finance', 'Finance (₹)'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
        actions: [
          IconButton(
            tooltip: 'Server URL & Setup',
            onPressed: _openServerSettingsDialog,
            icon: const Icon(Icons.settings_outlined),
          ),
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
            onPressed: widget.repo.aiChecking ? null : () => widget.repo.refreshAiStatus(),
            icon: widget.repo.aiChecking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(bannerIcon, color: bannerColor, size: 20),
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
                              style: TextStyle(color: c.textSecondary, fontSize: 11.5, height: 1.35),
                            ),
                            if (needsCloudLogin) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Tip: Sign in with a Cloud API account in Profile to send live Gemini chat messages.',
                                style: TextStyle(color: c.warning, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (!isVerified)
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          onPressed: _openServerSettingsDialog,
                          icon: const Icon(Icons.link_rounded, size: 16),
                          label: Text(isBackendMissing ? 'Set Server URL' : 'Server URL'),
                        ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        ),
                        onPressed: widget.repo.aiChecking
                            ? null
                            : () => isKeyPresentUnverified
                                ? widget.repo.verifyAiConnection()
                                : widget.repo.refreshAiStatus(),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(
                          widget.repo.aiChecking
                              ? 'Checking...'
                              : (isKeyPresentUnverified ? 'Verify Connection' : 'Retry Connection'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: (active == null || active.messages.isEmpty)
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [c.accent, c.accentSecondary]),
                            boxShadow: [
                              BoxShadow(color: c.accent.withValues(alpha: 0.35), blurRadius: 24),
                            ],
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 34),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Hello $firstName!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textPrimary, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isVerified
                            ? 'Ask live Gemini AI questions using your authorized recorded data.'
                            : 'Use instant Offline Insights below (calculated from your records), or connect your Gemini backend above for live AI chat.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textMuted, fontSize: 12.5, height: 1.35),
                      ),
                      const SizedBox(height: 16),
                      LifeCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.calculate_outlined, size: 17, color: c.accentSecondary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Offline Insights (Calculated · Not AI)',
                                    style: TextStyle(
                                      color: c.accentSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: offlineTopics.map((entry) {
                                final selected = (_selectedOfflineTopic ?? 'overview') == entry.$1;
                                return ChoiceChip(
                                  label: Text(entry.$2, style: const TextStyle(fontSize: 12)),
                                  selected: selected,
                                  onSelected: (_) => setState(() => _selectedOfflineTopic = entry.$1),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              widget.repo.generateCalculatedInsight(_selectedOfflineTopic ?? 'overview'),
                              style: TextStyle(color: c.textSecondary, fontSize: 12.5, height: 1.48),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isVerified ? 'Live Gemini Prompts' : 'Live Gemini Prompts (Requires Backend)',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: quickPrompts
                            .map(
                              (q) => ActionChip(
                                avatar: Icon(Icons.bolt_rounded, size: 16, color: c.accent),
                                label: Text(q),
                                onPressed: widget.repo.aiLoading ? null : () => _send(q),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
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
                          constraints: const BoxConstraints(maxWidth: 440),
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
                          child: SelectableText(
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
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          onSubmitted: _send,
                          textInputAction: TextInputAction.send,
                          decoration: InputDecoration(
                            hintText: isVerified
                                ? 'Ask Gemini about your recorded life data...'
                                : 'Connect backend URL above for live Gemini AI...',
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
                  const CreatorFooter(padding: EdgeInsets.only(top: 6, bottom: 2), fontSize: 10.5),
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
