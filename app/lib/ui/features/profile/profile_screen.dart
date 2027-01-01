import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../data/services/export_helper.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../../domain/use_cases/calculations.dart';
import '../../core/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final user = repo.user!;
    final data = repo.data;
    final streak = HabitMetrics.bestStreak(data.habits, data.habitLogs);
    final completedGoals = data.goals.where((g) => g.status == GoalStatus.completed).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit Profile',
            onPressed: () => _editProfile(context),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          LifeCard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: c.accent.withValues(alpha: 0.25),
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                ),
                const SizedBox(height: 10),
                Text(user.name, style: TextStyle(color: c.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
                Text(user.email, style: TextStyle(color: c.textMuted, fontSize: 13)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    StatusPill(
                      icon: user.authMode == AuthMode.cloudBackend
                          ? Icons.cloud_done_rounded
                          : Icons.phone_android_rounded,
                      label: user.authMode == AuthMode.cloudBackend ? 'Cloud Synced' : 'Local Device',
                      color: user.authMode == AuthMode.cloudBackend ? c.success : c.info,
                    ),
                    StatusPill(
                      icon: Icons.workspace_premium_rounded,
                      label: '${user.plan.label} Plan',
                      color: c.warning,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _menuTile(
            c,
            Icons.emoji_events_outlined,
            'Achievements',
            'Best streak: ${streak}d · $completedGoals goals completed',
            c.warning,
            () => _showAchievements(context, streak, completedGoals, data.tasks.where((t) => t.completed).length),
          ),
          _menuTile(
            c,
            Icons.palette_outlined,
            'Theme & Appearance',
            '${data.themeId.label} · ${data.brightnessPreference.label} mode (10 themes)',
            c.accent,
            () => _showThemePicker(context),
          ),
          _menuTile(
            c,
            Icons.notifications_none_rounded,
            'Notifications',
            data.notificationPrefs.enabled ? 'Enabled' : 'Muted',
            c.info,
            () => _showNotificationPrefs(context),
          ),
          _menuTile(
            c,
            Icons.shield_outlined,
            'Privacy, AI & Backend API',
            'Server: ${repo.apiBaseUrl}',
            c.success,
            () => _showBackendAndPrivacy(context),
          ),
          _menuTile(
            c,
            Icons.workspace_premium_outlined,
            'Subscription Plans',
            'Current: ${user.plan.label} (${user.plan.priceLabel})',
            c.warning,
            () => _showPlans(context),
          ),
          _menuTile(
            c,
            Icons.download_outlined,
            'Data & Export',
            'JSON backup, CSV summary, sample data & reset',
            c.accentSecondary,
            () => _showDataActions(context),
          ),
          _menuTile(
            c,
            Icons.help_outline_rounded,
            'Help & Support',
            'FAQ, troubleshooting & version info',
            c.info,
            () => _showSupport(context),
          ),
          _menuTile(
            c,
            Icons.info_outline_rounded,
            'About LIFE OS AI',
            'Version 1.0.0 · ${CreatorFooter.label}',
            c.accent,
            () => _showAbout(context),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => repo.logout(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log Out'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.danger,
                    side: BorderSide(color: c.danger.withValues(alpha: 0.5)),
                  ),
                  onPressed: () => _confirmDeleteAccount(context),
                  icon: const Icon(Icons.delete_forever_rounded),
                  label: const Text('Delete Account'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _menuTile(
    LifeOsColors c,
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LifeCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700, fontSize: 14.5)),
                  Text(subtitle, style: TextStyle(color: c.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textMuted),
          ],
        ),
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final user = repo.user!;
    final nameCtrl = TextEditingController(text: user.name);
    final bioCtrl = TextEditingController(text: user.bio);
    final hrsCtrl = TextEditingController(text: (user.dailyAvailableMinutes / 60).toStringAsFixed(1));
    var showQuote = user.showDailyQuote;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Edit Profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 10),
              TextField(controller: bioCtrl, decoration: const InputDecoration(labelText: 'Bio')),
              const SizedBox(height: 10),
              TextField(
                controller: hrsCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Available Planned Hours / Day'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show daily motivational quote'),
                value: showQuote,
                onChanged: (v) => setState(() => showQuote = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final hrs = double.tryParse(hrsCtrl.text.trim()) ?? 8;
                await repo.updateProfile(
                  user.copyWith(
                    name: nameCtrl.text.trim().isEmpty ? user.name : nameCtrl.text.trim(),
                    bio: bioCtrl.text.trim(),
                    dailyAvailableMinutes: (hrs.clamp(1, 18) * 60).round(),
                    showDailyQuote: showQuote,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    bioCtrl.dispose();
    hrsCtrl.dispose();
  }

  Future<void> _showThemePicker(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListenableBuilder(
        listenable: repo,
        builder: (ctx, _) {
          final currentTheme = repo.data.themeId;
          final mode = repo.data.brightnessPreference;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Themes & Appearance', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    SegmentedButton<AppBrightnessPreference>(
                      segments: AppBrightnessPreference.values
                          .map((p) => ButtonSegment(value: p, label: Text(p.label)))
                          .toList(),
                      selected: {mode},
                      onSelectionChanged: (s) => repo.setBrightness(s.first),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: AppThemeId.values.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.1,
                      ),
                      itemBuilder: (_, idx) {
                        final t = AppThemeId.values[idx];
                        final preview = LifeOsThemes.paletteFor(t, isDark: mode != AppBrightnessPreference.light);
                        final selected = t == currentTheme;
                        return InkWell(
                          onTap: () => repo.setTheme(t),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: preview.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected ? preview.accent : preview.border,
                                width: selected ? 2.2 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: [preview.accent, preview.accentSecondary]),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: preview.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      if (selected)
                                        Text('Active', style: TextStyle(color: preview.accent, fontSize: 10.5)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showNotificationPrefs(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: repo,
        builder: (ctx, _) {
          final p = repo.data.notificationPrefs;
          return AlertDialog(
            title: const Text('Notification Preferences'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text('Master Notifications'),
                    value: p.enabled,
                    onChanged: (v) => repo.setNotificationPrefs(p.copyWith(enabled: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Daily Goals'),
                    value: p.dailyGoals,
                    onChanged: p.enabled ? (v) => repo.setNotificationPrefs(p.copyWith(dailyGoals: v)) : null,
                  ),
                  SwitchListTile(
                    title: const Text('Habits'),
                    value: p.habits,
                    onChanged: p.enabled ? (v) => repo.setNotificationPrefs(p.copyWith(habits: v)) : null,
                  ),
                  SwitchListTile(
                    title: const Text('Tasks & Deadlines'),
                    value: p.tasks,
                    onChanged: p.enabled ? (v) => repo.setNotificationPrefs(p.copyWith(tasks: v)) : null,
                  ),
                  SwitchListTile(
                    title: const Text('Financial Reviews'),
                    value: p.financialReviews,
                    onChanged: p.enabled ? (v) => repo.setNotificationPrefs(p.copyWith(financialReviews: v)) : null,
                  ),
                  SwitchListTile(
                    title: const Text('Weekly & Monthly Reviews'),
                    value: p.weeklyReviews,
                    onChanged: p.enabled ? (v) => repo.setNotificationPrefs(p.copyWith(weeklyReviews: v, monthlyReviews: v)) : null,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showBackendAndPrivacy(BuildContext context) async {
    final urlCtrl = TextEditingController(text: repo.apiBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: repo,
        builder: (ctx, _) {
          final ai = repo.data.aiPrivacyPrefs;
          return AlertDialog(
            title: const Text('Privacy, AI & Backend'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Backend API Base URL',
                      helperText: 'Node.js + PostgreSQL + Gemini server URL',
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      await repo.updateApiBaseUrl(urlCtrl.text);
                      await repo.refreshAiStatus();
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(repo.aiStatus?.message ?? 'Updated backend URL.')),
                        );
                      }
                    },
                    child: const Text('Save & Check AI Status'),
                  ),
                  const Divider(height: 20),
                  const Text('AI Authorized Data Modules', style: TextStyle(fontWeight: FontWeight.w700)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Conversation Memory'),
                    value: ai.memoryEnabled,
                    onChanged: (v) => repo.setAiPrivacyPrefs(ai.copyWith(memoryEnabled: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Share Goals & Habits'),
                    value: ai.shareGoals,
                    onChanged: (v) => repo.setAiPrivacyPrefs(ai.copyWith(shareGoals: v, shareHabits: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Share Tasks & Projects'),
                    value: ai.shareTasks,
                    onChanged: (v) => repo.setAiPrivacyPrefs(ai.copyWith(shareTasks: v, shareProjects: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Share Finance (opt-in)'),
                    value: ai.shareFinance,
                    onChanged: (v) => repo.setAiPrivacyPrefs(ai.copyWith(shareFinance: v)),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            ],
          );
        },
      ),
    );
    urlCtrl.dispose();
  }

  Future<void> _showAchievements(
    BuildContext context,
    int bestStreak,
    int completedGoals,
    int completedTasks,
  ) {
    final badges = [
      ('7-Day Streak', bestStreak >= 7, Icons.local_fire_department_rounded),
      ('30-Day Streak', bestStreak >= 30, Icons.whatshot_rounded),
      ('First Goal Completed', completedGoals >= 1, Icons.emoji_events_rounded),
      ('5 Goals Completed', completedGoals >= 5, Icons.military_tech_rounded),
      ('10 Tasks Completed', completedTasks >= 10, Icons.task_alt_rounded),
    ];
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Achievements (Real Records)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: badges
              .map(
                (b) => ListTile(
                  leading: Icon(b.$3, color: b.$2 ? Colors.amber : Colors.grey),
                  title: Text(b.$1),
                  trailing: Text(b.$2 ? 'Unlocked' : 'Locked'),
                ),
              )
              .toList(),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _showPlans(BuildContext context) {
    final plans = [
      ('FREE', '₹0/mo', 'Dashboard, habits, core planner, basic analytics, local storage'),
      ('PRO', '₹299/mo', 'Unlimited goals, advanced AI assistant, PDF reports, all themes'),
      ('PREMIUM', '₹599/mo', 'Cross-module AI analysis, custom dashboards, extended AI limits'),
    ];
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Subscription Plans'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Note: No payment gateway is connected yet. Paid plans are never activated without verified payment confirmation.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            ...plans.map(
              (p) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${p.$1} · ${p.$2}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(p.$3),
              ),
            ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _showDataActions(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Data & Export'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.code_rounded),
              title: const Text('Export Full JSON Backup'),
              onTap: () {
                Navigator.pop(ctx);
                showExportPreviewDialog(
                  context,
                  title: 'LIFE OS AI — JSON Export',
                  content: const JsonEncoder.withIndent('  ').convert(repo.data.toJson()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart_outlined),
              title: const Text('Export CSV Summary'),
              onTap: () {
                Navigator.pop(ctx);
                showExportPreviewDialog(
                  context,
                  title: 'LIFE OS AI — CSV Summary',
                  content: ReportBuilder.buildCsvSummary(repo.data, repo.user!),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_fix_high_rounded),
              title: const Text('Load Optional Sample Data'),
              onTap: () async {
                Navigator.pop(ctx);
                await repo.loadSampleWorkspaceData();
              },
            ),
            ListTile(
              leading: const Icon(Icons.cleaning_services_outlined),
              title: const Text('Clear All Workspace Data'),
              onTap: () async {
                Navigator.pop(ctx);
                await repo.clearAllWorkspaceData();
              },
            ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _showSupport(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Help & Support'),
        content: const Text(
          '• AI Assistant not responding? Configure GEMINI_API_KEY in backend/.env and start the backend server.\n\n'
          '• Cloud sync setup: Configure DATABASE_URL and JWT_SECRET in backend/.env (see docs/EXTERNAL_API_SETUP.md).\n\n'
          '• Support email: Not configured yet in this build.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _showAbout(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('LIFE OS AI'),
        content: const Text(
          'An intelligent operating system for personal growth, productivity and life management.\n\n'
          'Developer: Abhay Gaikwad\n'
          'Version: 1.0.0\n'
          'Platforms: Android · Web · iOS-ready architecture\n\n'
          '${CreatorFooter.label}',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text('This permanently removes your account and all recorded workspace data.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await repo.deleteAccount();
    }
  }
}
