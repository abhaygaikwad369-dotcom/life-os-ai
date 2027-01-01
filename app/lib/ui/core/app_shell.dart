import 'package:material_ui/material_ui.dart';

import '../../data/repositories/life_os_repository.dart';
import '../../domain/models/enums_and_themes.dart';
import '../features/ai_assistant/ai_assistant_screen.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/fitness/fitness_screen.dart';
import '../features/goals/goals_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/home/home_screen.dart';
import '../features/journal/journal_screen.dart';
import '../features/learning/learning_screen.dart';
import '../features/planner/focus_screen.dart';
import '../features/planner/planner_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/projects/projects_screen.dart';
import 'widgets.dart';

/// Strict 5-destination primary navigation on mobile (HOME, HABITS, GOALS, ANALYTICS, PROFILE),
/// plus compact desktop sidebar with direct workspace links to all secondary modules.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _openModule(String key) {
    final screen = switch (key) {
      'planner' => PlannerScreen(repo: widget.repo),
      'focus' => FocusScreen(repo: widget.repo),
      'ai' => AiAssistantScreen(repo: widget.repo),
      'finance' => FinanceScreen(repo: widget.repo),
      'learning' => LearningScreen(repo: widget.repo),
      'fitness' => FitnessScreen(repo: widget.repo),
      'journal' => JournalScreen(repo: widget.repo),
      'projects' => ProjectsScreen(repo: widget.repo),
      _ => null,
    };
    if (screen == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: widget.repo,
          builder: (_, _) => screen,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final pages = [
      HomeScreen(
        repo: widget.repo,
        onNavigateTab: (i) => setState(() => _index = i),
        onOpenModule: _openModule,
      ),
      HabitsScreen(repo: widget.repo),
      GoalsScreen(repo: widget.repo),
      AnalyticsScreen(repo: widget.repo),
      ProfileScreen(repo: widget.repo),
    ];

    final isWide = MediaQuery.of(context).size.width >= 860;
    if (!isWide) {
      return Scaffold(
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: c.border, width: 1)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: NavigationBar(
                    height: 62,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    indicatorColor: c.accent.withValues(alpha: 0.22),
                    selectedIndex: _index,
                    onDestinationSelected: (i) => setState(() => _index = i),
                    destinations: [
                      NavigationDestination(
                        icon: const Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded, color: c.accent),
                        label: 'Home',
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        selectedIcon: Icon(Icons.check_circle_rounded, color: c.accent),
                        label: 'Habits',
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.track_changes_outlined),
                        selectedIcon: Icon(Icons.track_changes_rounded, color: c.accent),
                        label: 'Goals',
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.bar_chart_outlined),
                        selectedIcon: Icon(Icons.bar_chart_rounded, color: c.accent),
                        label: 'Analytics',
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.person_outline_rounded),
                        selectedIcon: Icon(Icons.person_rounded, color: c.accent),
                        label: 'Profile',
                      ),
                    ],
                  ),
                ),
                const CreatorFooter(
                  padding: EdgeInsets.only(bottom: 4),
                  fontSize: 10.5,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 230,
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(right: BorderSide(color: c.border)),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 20, 16, 14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [c.accent, c.accentSecondary]),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.task_alt_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'LIFE OS AI',
                            style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(10),
                      children: [
                        _sideItem(c, 0, Icons.home_rounded, 'Home'),
                        _sideItem(c, 1, Icons.check_circle_rounded, 'Habits'),
                        _sideItem(c, 2, Icons.track_changes_rounded, 'Goals'),
                        _sideItem(c, 3, Icons.bar_chart_rounded, 'Analytics'),
                        _sideItem(c, 4, Icons.person_rounded, 'Profile'),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(12, 16, 12, 6),
                          child: Text('WORKSPACE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1)),
                        ),
                        _moduleItem(c, 'ai', Icons.auto_awesome_rounded, 'AI Assistant'),
                        _moduleItem(c, 'planner', Icons.calendar_month_rounded, 'Planner'),
                        _moduleItem(c, 'focus', Icons.timer_rounded, 'Focus Timer'),
                        _moduleItem(c, 'finance', Icons.account_balance_wallet_rounded, 'Finance (₹)'),
                        _moduleItem(c, 'learning', Icons.school_rounded, 'Learning & Career'),
                        _moduleItem(c, 'fitness', Icons.fitness_center_rounded, 'Health & Fitness'),
                        _moduleItem(c, 'journal', Icons.menu_book_rounded, 'Journal & Notes'),
                        _moduleItem(c, 'projects', Icons.workspaces_rounded, 'Projects'),
                      ],
                    ),
                  ),
                  const CreatorFooter(padding: EdgeInsets.all(12), fontSize: 11),
                ],
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Expanded(child: IndexedStack(index: _index, children: pages)),
                Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(top: BorderSide(color: c.border)),
                  ),
                  child: const CreatorFooter(
                    padding: EdgeInsets.symmetric(vertical: 5),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideItem(LifeOsColors c, int idx, IconData icon, String label) {
    final active = _index == idx;
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: active ? c.accent.withValues(alpha: 0.18) : null,
      leading: Icon(icon, size: 20, color: active ? c.accent : c.textSecondary),
      title: Text(
        label,
        style: TextStyle(
          color: active ? c.textPrimary : c.textSecondary,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      onTap: () => setState(() => _index = idx),
    );
  }

  Widget _moduleItem(LifeOsColors c, String key, IconData icon, String label) {
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, size: 19, color: c.textMuted),
      title: Text(label, style: TextStyle(color: c.textSecondary, fontSize: 13.5)),
      onTap: () => _openModule(key),
    );
  }
}
