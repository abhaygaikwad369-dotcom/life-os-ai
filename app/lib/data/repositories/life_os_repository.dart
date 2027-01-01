import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/entities.dart';
import '../../domain/models/enums_and_themes.dart';
import '../../domain/use_cases/calculations.dart';
import '../services/api_client.dart';
import '../services/sample_data.dart';
import '../services/storage_service.dart';

class LifeOsRepository extends ChangeNotifier {
  LifeOsRepository({
    StorageService? storage,
    ApiClient? apiClient,
  }) : _storage = storage ?? StorageService(),
       _api = apiClient ?? ApiClient();

  final StorageService _storage;
  final ApiClient _api;
  final _uuid = const Uuid();

  bool _initialized = false;
  bool get initialized => _initialized;

  bool _busy = false;
  bool get busy => _busy;

  String? _error;
  String? get error => _error;

  String? _syncError;
  String? get syncError => _syncError;

  UserProfile? _user;
  UserProfile? get user => _user;

  LifeOsData _data = const LifeOsData();
  LifeOsData get data => _data;

  String get apiBaseUrl => _api.baseUrl;
  bool get isBackendConfigured => _api.isBackendConfigured;
  bool get isCloudAuthenticated =>
      _user?.authMode == AuthMode.cloudBackend && _api.hasAuthToken;

  AiStatusResult? _aiStatus;
  AiStatusResult? get aiStatus => _aiStatus;

  bool _aiLoading = false;
  bool get aiLoading => _aiLoading;

  bool _aiChecking = false;
  bool get aiChecking => _aiChecking;

  LifeScoreResult get lifeScore => LifeScoreEngine.calculate(
    _data,
    dailyAvailableMinutes: _user?.dailyAvailableMinutes ?? 480,
  );

  Future<void> initialize() async {
    _api.baseUrl = await _storage.getApiBaseUrl();
    final session = await _storage.loadActiveSession();
    if (session != null) {
      _user = session.user;
      _api.accessToken = session.accessToken;
      _data = await _storage.loadUserData(session.user.id);
    }
    _initialized = true;
    notifyListeners();
    if (_user?.authMode == AuthMode.cloudBackend) {
      await refreshAiStatus();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> updateApiBaseUrl(String url) async {
    await _storage.setApiBaseUrl(url);
    _api.baseUrl = await _storage.getApiBaseUrl();
    notifyListeners();
  }

  Future<void> _persist() async {
    final current = _user;
    if (current == null) return;
    await _storage.saveUserData(current.id, _data);
    if (current.authMode == AuthMode.cloudBackend) {
      unawaited(
        _api.saveWorkspaceState(_data).then((_) {
          if (_syncError != null) {
            _syncError = null;
            notifyListeners();
          }
        }).catchError((Object err) {
          _syncError = 'Saved locally, cloud sync pending: $err';
          notifyListeners();
        }),
      );
    }
  }

  Future<void> _mutate(LifeOsData Function(LifeOsData current) updater) async {
    _data = updater(_data);
    notifyListeners();
    await _persist();
  }

  // --- Authentication ---

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required bool useCloudBackend,
  }) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      if (name.trim().isEmpty) {
        throw StateError('Please enter your name.');
      }
      if (!email.contains('@') || !email.contains('.')) {
        throw StateError('Please enter a valid email address.');
      }
      if (password.length < 8) {
        throw StateError('Password must be at least 8 characters long.');
      }
      if (useCloudBackend) {
        final res = await _api.register(name: name.trim(), email: email.trim(), password: password);
        _user = res.user.copyWith(authMode: AuthMode.cloudBackend);
        _api.accessToken = res.token;
        _data = const LifeOsData();
        await _storage.saveActiveSession(user: _user!, accessToken: res.token);
        await _storage.saveUserData(_user!.id, _data);
        await refreshAiStatus();
      } else {
        final profile = await _storage.registerLocalAccount(
          id: _uuid.v4(),
          name: name,
          email: email,
          password: password,
        );
        _user = profile;
        _api.accessToken = null;
        _data = const LifeOsData();
        await _storage.saveActiveSession(user: _user!);
        await _storage.saveUserData(_user!.id, _data);
      }
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Bad state: ', '');
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    required bool useCloudBackend,
  }) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      if (useCloudBackend) {
        final res = await _api.login(email: email.trim(), password: password);
        _user = res.user.copyWith(authMode: AuthMode.cloudBackend);
        _api.accessToken = res.token;
        await _storage.saveActiveSession(user: _user!, accessToken: res.token);
        final remoteData = await _api.fetchWorkspaceState();
        _data = remoteData ?? await _storage.loadUserData(_user!.id);
        await _storage.saveUserData(_user!.id, _data);
        await refreshAiStatus();
      } else {
        final profile = await _storage.loginLocalAccount(email: email, password: password);
        _user = profile;
        _api.accessToken = null;
        _data = await _storage.loadUserData(_user!.id);
        await _storage.saveActiveSession(user: _user!);
      }
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Bad state: ', '');
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> continueQuickLocalWorkspace({String name = 'Abhay Gaikwad'}) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final profile = UserProfile(
        id: 'local_primary',
        name: name,
        email: 'local@device.lifeos',
        authMode: AuthMode.localDevice,
        createdAt: DateTime.now(),
      );
      _user = profile;
      _api.accessToken = null;
      _data = await _storage.loadUserData(profile.id);
      await _storage.saveActiveSession(user: profile);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String> requestPasswordReset(String email, {required bool useCloudBackend}) async {
    if (!useCloudBackend) {
      return 'Password reset emails require the cloud backend API. Local device accounts are stored strictly on this device.';
    }
    return _api.requestPasswordReset(email.trim());
  }

  Future<void> logout() async {
    if (_user?.authMode == AuthMode.cloudBackend) {
      await _api.logout();
    }
    _user = null;
    _api.accessToken = null;
    _data = const LifeOsData();
    _aiStatus = null;
    await _storage.clearActiveSession();
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    final current = _user;
    if (current == null) return;
    if (current.authMode == AuthMode.cloudBackend) {
      await _api.deleteAccount();
    }
    await _storage.deleteLocalAccount(current);
    _user = null;
    _api.accessToken = null;
    _data = const LifeOsData();
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile updated) async {
    _user = updated;
    await _storage.saveActiveSession(user: updated, accessToken: _api.accessToken);
    if (updated.authMode == AuthMode.localDevice) {
      await _storage.updateLocalProfile(updated);
    }
    notifyListeners();
  }

  // --- Sample & Clear ---

  Future<void> loadSampleWorkspaceData() async {
    await _mutate(
      (c) => buildSampleWorkspace().copyWith(
        themeId: c.themeId,
        brightnessPreference: c.brightnessPreference,
      ),
    );
  }

  Future<void> clearAllWorkspaceData() async {
    await _mutate(
      (c) => LifeOsData(
        themeId: c.themeId,
        brightnessPreference: c.brightnessPreference,
      ),
    );
  }

  // --- Themes & Settings ---

  Future<void> setTheme(AppThemeId themeId) =>
      _mutate((c) => c.copyWith(themeId: themeId));

  Future<void> setBrightness(AppBrightnessPreference pref) =>
      _mutate((c) => c.copyWith(brightnessPreference: pref));

  Future<void> setScoreWeights(LifeScoreWeights weights) =>
      _mutate((c) => c.copyWith(scoreWeights: weights));

  Future<void> setNotificationPrefs(NotificationPrefs prefs) =>
      _mutate((c) => c.copyWith(notificationPrefs: prefs));

  Future<void> setAiPrivacyPrefs(AiPrivacyPrefs prefs) =>
      _mutate((c) => c.copyWith(aiPrivacyPrefs: prefs));

  Future<void> setYearlyVision(YearlyVision vision) =>
      _mutate((c) => c.copyWith(yearlyVision: vision));

  Future<void> setDashboardOrder(List<String> order) =>
      _mutate((c) => c.copyWith(dashboardSectionOrder: order));

  // --- Habits ---

  Future<void> addHabit(Habit habit) =>
      _mutate((c) => c.copyWith(habits: [habit, ...c.habits]));

  Future<void> updateHabit(Habit habit) => _mutate(
    (c) => c.copyWith(
      habits: c.habits.map((h) => h.id == habit.id ? habit : h).toList(),
    ),
  );

  Future<void> deleteHabit(String id) => _mutate(
    (c) => c.copyWith(
      habits: c.habits.where((h) => h.id != id).toList(),
      habitLogs: c.habitLogs.where((l) => l.habitId != id).toList(),
    ),
  );

  Future<void> toggleHabitOnDate(String habitId, DateTime date) async {
    final key = dateKey(date);
    await _mutate((c) {
      final idx = c.habitLogs.indexWhere((l) => l.habitId == habitId && l.date == key);
      final updated = [...c.habitLogs];
      if (idx >= 0) {
        final existing = updated[idx];
        updated[idx] = HabitLog(
          habitId: existing.habitId,
          date: existing.date,
          completed: !existing.completed,
        );
      } else {
        updated.add(HabitLog(habitId: habitId, date: key, completed: true));
      }
      return c.copyWith(habitLogs: updated);
    });
  }

  // --- Goals ---

  Future<void> addGoal(Goal goal) =>
      _mutate((c) => c.copyWith(goals: [goal, ...c.goals]));

  Future<void> updateGoal(Goal goal) => _mutate(
    (c) => c.copyWith(
      goals: c.goals.map((g) => g.id == goal.id ? goal : g).toList(),
    ),
  );

  Future<void> deleteGoal(String id) =>
      _mutate((c) => c.copyWith(goals: c.goals.where((g) => g.id != id).toList()));

  // --- Tasks & Focus ---

  Future<void> addTask(TaskItem task) =>
      _mutate((c) => c.copyWith(tasks: [task, ...c.tasks]));

  Future<void> updateTask(TaskItem task) => _mutate(
    (c) => c.copyWith(
      tasks: c.tasks.map((t) => t.id == task.id ? task : t).toList(),
    ),
  );

  Future<void> deleteTask(String id) =>
      _mutate((c) => c.copyWith(tasks: c.tasks.where((t) => t.id != id).toList()));

  Future<void> logFocusSession(FocusSession session) =>
      _mutate((c) => c.copyWith(focusSessions: [session, ...c.focusSessions]));

  Future<void> deleteFocusSession(String id) => _mutate(
    (c) => c.copyWith(
      focusSessions: c.focusSessions.where((f) => f.id != id).toList(),
    ),
  );

  // --- Finance ---

  Future<void> addTransaction(FinancialTransaction tx) =>
      _mutate((c) => c.copyWith(transactions: [tx, ...c.transactions]));

  Future<void> deleteTransaction(String id) => _mutate(
    (c) => c.copyWith(
      transactions: c.transactions.where((t) => t.id != id).toList(),
    ),
  );

  Future<void> updateFinanceSettings(FinanceSettings settings) =>
      _mutate((c) => c.copyWith(financeSettings: settings));

  Future<void> addDebt(DebtRecord debt) =>
      _mutate((c) => c.copyWith(debts: [debt, ...c.debts]));

  Future<void> deleteDebt(String id) =>
      _mutate((c) => c.copyWith(debts: c.debts.where((d) => d.id != id).toList()));

  Future<void> addSubscription(SubscriptionRecord sub) =>
      _mutate((c) => c.copyWith(subscriptions: [sub, ...c.subscriptions]));

  Future<void> deleteSubscription(String id) => _mutate(
    (c) => c.copyWith(
      subscriptions: c.subscriptions.where((s) => s.id != id).toList(),
    ),
  );

  // --- Learning & Career ---

  Future<void> addCourse(LearningCourse course) =>
      _mutate((c) => c.copyWith(courses: [course, ...c.courses]));

  Future<void> updateCourse(LearningCourse course) => _mutate(
    (c) => c.copyWith(
      courses: c.courses.map((e) => e.id == course.id ? course : e).toList(),
    ),
  );

  Future<void> deleteCourse(String id) =>
      _mutate((c) => c.copyWith(courses: c.courses.where((e) => e.id != id).toList()));

  Future<void> addMockTest(MockTestScore test) =>
      _mutate((c) => c.copyWith(mockTests: [test, ...c.mockTests]));

  Future<void> deleteMockTest(String id) =>
      _mutate((c) => c.copyWith(mockTests: c.mockTests.where((e) => e.id != id).toList()));

  Future<void> addJobApplication(JobApplication app) =>
      _mutate((c) => c.copyWith(jobApplications: [app, ...c.jobApplications]));

  Future<void> updateJobApplication(JobApplication app) => _mutate(
    (c) => c.copyWith(
      jobApplications:
          c.jobApplications.map((j) => j.id == app.id ? app : j).toList(),
    ),
  );

  Future<void> deleteJobApplication(String id) => _mutate(
    (c) => c.copyWith(
      jobApplications: c.jobApplications.where((j) => j.id != id).toList(),
    ),
  );

  // --- Fitness ---

  Future<void> addFitnessEntry(FitnessEntry entry) =>
      _mutate((c) => c.copyWith(fitnessEntries: [entry, ...c.fitnessEntries]));

  Future<void> deleteFitnessEntry(String id) => _mutate(
    (c) => c.copyWith(
      fitnessEntries: c.fitnessEntries.where((f) => f.id != id).toList(),
    ),
  );

  // --- Notes & Journal ---

  Future<void> addNote(JournalNote note) =>
      _mutate((c) => c.copyWith(notes: [note, ...c.notes]));

  Future<void> updateNote(JournalNote note) => _mutate(
    (c) => c.copyWith(
      notes: c.notes.map((n) => n.id == note.id ? note : n).toList(),
    ),
  );

  Future<void> deleteNote(String id) =>
      _mutate((c) => c.copyWith(notes: c.notes.where((n) => n.id != id).toList()));

  // --- Projects ---

  Future<void> addProject(ProjectItem project) =>
      _mutate((c) => c.copyWith(projects: [project, ...c.projects]));

  Future<void> updateProject(ProjectItem project) => _mutate(
    (c) => c.copyWith(
      projects: c.projects.map((p) => p.id == project.id ? project : p).toList(),
    ),
  );

  Future<void> deleteProject(String id) =>
      _mutate((c) => c.copyWith(projects: c.projects.where((p) => p.id != id).toList()));

  // --- AI Assistant (STRICT: never fabricates AI responses!) ---

  static const String aiUnconfiguredMessage =
      'AI services are not configured yet. Please configure your AI provider to activate the assistant.';

  Future<void> refreshAiStatus() async {
    _aiChecking = true;
    notifyListeners();
    try {
      if (!isBackendConfigured) {
        _aiStatus = const AiStatusResult(
          configured: false,
          verified: false,
          state: 'backend_missing',
          provider: 'gemini',
          model: 'gemini-2.5-flash',
          message:
              'No backend server URL is configured in this build yet. Tap "Set Server URL" to connect your deployed LIFE OS AI backend, or use Offline Insights below.',
        );
        return;
      }
      _aiStatus = await _api.checkAiStatus();
    } on ApiException catch (e) {
      _aiStatus = AiStatusResult(
        configured: false,
        verified: false,
        state: 'error',
        provider: 'gemini',
        model: 'unverified',
        message:
            'Unable to reach backend at ${_api.baseUrl} (${e.code}). Check the URL or your internet connection.',
      );
    } finally {
      _aiChecking = false;
      notifyListeners();
    }
  }

  Future<void> verifyAiConnection() async {
    _aiChecking = true;
    notifyListeners();
    try {
      if (!isBackendConfigured) {
        _aiStatus = const AiStatusResult(
          configured: false,
          verified: false,
          state: 'backend_missing',
          provider: 'gemini',
          model: 'gemini-2.5-flash',
          message:
              'No backend server URL is configured yet. Tap "Set Server URL" to connect your deployed backend first.',
        );
        return;
      }
      if (!isCloudAuthenticated) {
        _aiStatus = AiStatusResult(
          configured: true,
          verified: false,
          state: 'configured_unverified',
          provider: 'gemini',
          model: _aiStatus?.model ?? 'gemini-2.5-flash',
          message:
              'Sign in with a Cloud API account (Profile → Log Out → Sign In → Cloud API) to verify and chat with Gemini.',
        );
        return;
      }
      _aiStatus = await _api.verifyAiConnection();
    } on ApiException catch (e) {
      final isUnconfigured = e.code == 'AI_NOT_CONFIGURED';
      final isAuth = e.code == 'UNAUTHORIZED' || e.statusCode == 401;
      _aiStatus = AiStatusResult(
        configured: isAuth,
        verified: false,
        state: isUnconfigured
            ? 'unconfigured'
            : (isAuth ? 'configured_unverified' : 'error'),
        provider: 'gemini',
        model: _aiStatus?.model ?? 'unverified',
        message: isUnconfigured
            ? aiUnconfiguredMessage
            : isAuth
                ? 'Please sign in with a Cloud API account to verify the Gemini connection.'
                : 'Verification failed (${e.code}): ${e.message}',
      );
    } finally {
      _aiChecking = false;
      notifyListeners();
    }
  }

  Map<String, dynamic> buildAuthorizedAiContext() {
    final p = _data.aiPrivacyPrefs;
    final ctx = <String, dynamic>{
      'generatedAt': DateTime.now().toIso8601String(),
      'note': 'Only user-authorized recorded data is included.',
    };
    if (p.shareGoals) {
      ctx['goals'] = _data.goals
          .map((g) => {
                'title': g.title,
                'category': g.category.label,
                'progressPercent': g.progressPercent,
                'status': g.status.label,
                'deadline': dateKey(g.deadline),
              })
          .toList();
    }
    if (p.shareHabits) {
      final now = DateTime.now();
      ctx['habits'] = _data.habits
          .map((h) => {
                'title': h.title,
                'status': h.status.label,
                'consistency30d':
                    HabitMetrics.habitConsistencyLastDays(h, _data.habitLogs, 30, asOf: now),
              })
          .toList();
    }
    if (p.shareTasks) {
      ctx['tasks'] = {
        'total': _data.tasks.length,
        'completed': _data.tasks.where((t) => t.completed).length,
        'overdue': _data.tasks.where((t) => t.isOverdue).length,
        'openTitles': _data.tasks.where((t) => !t.completed).take(15).map((t) => t.title).toList(),
      };
    }
    if (p.shareLearning) {
      ctx['learning'] = _data.courses
          .map((c) => {
                'title': c.title,
                'progressPercent': c.progressPercent,
                'studyHours': c.studyHours,
              })
          .toList();
    }
    if (p.shareFinance) {
      final now = DateTime.now();
      final fin = FinanceMetrics.summarizeMonth(_data, year: now.year, month: now.month);
      ctx['finance'] = {
        'currency': _user?.currencySymbol ?? '₹',
        'income': fin.income,
        'expenses': fin.expenses,
        'netSavings': fin.netSavings,
        'budget': fin.monthlyBudget,
      };
    }
    if (p.shareFitness) {
      ctx['fitnessRecentCount'] = _data.fitnessEntries.length;
    }
    if (p.shareProjects) {
      ctx['projects'] = _data.projects
          .map((pr) => {'name': pr.name, 'status': pr.status.label, 'progress': pr.progressPercent})
          .toList();
    }
    return ctx;
  }

  Future<String> createConversation([String title = 'New Conversation']) async {
    final conv = AiConversation(
      id: _uuid.v4(),
      title: title,
      updatedAt: DateTime.now(),
    );
    await _mutate((c) => c.copyWith(conversations: [conv, ...c.conversations]));
    return conv.id;
  }

  Future<void> deleteConversation(String id) => _mutate(
    (c) => c.copyWith(
      conversations: c.conversations.where((e) => e.id != id).toList(),
    ),
  );

  Future<void> sendAiPrompt(String conversationId, String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) return;

    final userMsg = AiMessage(
      id: _uuid.v4(),
      role: 'user',
      content: trimmed,
      createdAt: DateTime.now(),
    );

    await _mutate((c) {
      final list = c.conversations.map((conv) {
        if (conv.id != conversationId) return conv;
        final newTitle = conv.messages.isEmpty
            ? (trimmed.length > 36 ? '${trimmed.substring(0, 36)}…' : trimmed)
            : conv.title;
        return conv.copyWith(
          title: newTitle,
          messages: [...conv.messages, userMsg],
          updatedAt: DateTime.now(),
        );
      }).toList();
      return c.copyWith(conversations: list);
    });

    _aiLoading = true;
    notifyListeners();

    try {
      final conv = _data.conversations.firstWhere((e) => e.id == conversationId);
      final history = _data.aiPrivacyPrefs.memoryEnabled
          ? conv.messages
              .where((m) => !m.isError && (m.role == 'user' || m.role == 'assistant'))
              .map((m) => {'role': m.role, 'content': m.content})
              .toList()
          : <Map<String, String>>[];

      final reply = await _api.sendAiMessage(
        prompt: trimmed,
        history: history,
        authorizedContext: buildAuthorizedAiContext(),
      );

      if (reply.trim().isEmpty) {
        await _appendMessage(
          conversationId,
          AiMessage(
            id: _uuid.v4(),
            role: 'system_notice',
            isError: true,
            content:
                'The AI backend returned an empty reply. Please retry. No simulated response has been generated.',
            createdAt: DateTime.now(),
          ),
        );
        return;
      }

      final aiMsg = AiMessage(
        id: _uuid.v4(),
        role: 'assistant',
        content: reply.trim(),
        createdAt: DateTime.now(),
      );
      await _appendMessage(conversationId, aiMsg);
    } on ApiException catch (e) {
      final message = switch (e.code) {
        'BACKEND_NOT_CONFIGURED' =>
          'No HTTPS backend server URL is configured yet. Tap "Set Server URL" above to connect your deployed LIFE OS AI backend (where GEMINI_API_KEY is stored). No simulated response has been generated.',
        'AI_NOT_CONFIGURED' =>
          '$aiUnconfiguredMessage No simulated response has been generated.',
        'UNAUTHORIZED' =>
          'Cloud API sign-in required to use live Gemini AI. Sign in under Cloud API mode (Profile → Log Out → Sign In → Cloud API). No simulated response has been generated.',
        'AI_USAGE_LIMIT_REACHED' =>
          'Daily AI quota reached: ${e.message} No simulated response has been generated.',
        _ =>
          'AI request failed (${e.code}): ${e.message}. No simulated response has been generated.',
      };
      final errMsg = AiMessage(
        id: _uuid.v4(),
        role: 'system_notice',
        isError: true,
        content: message,
        createdAt: DateTime.now(),
      );
      await _appendMessage(conversationId, errMsg);
    } finally {
      _aiLoading = false;
      notifyListeners();
    }
  }

  Future<void> _appendMessage(String conversationId, AiMessage msg) => _mutate(
    (c) => c.copyWith(
      conversations: c.conversations.map((conv) {
        if (conv.id != conversationId) return conv;
        return conv.copyWith(
          messages: [...conv.messages, msg],
          updatedAt: DateTime.now(),
        );
      }).toList(),
    ),
  );

  // --- Deterministic Local Stats Helpers (NOT AI output!) ---

  String generateCalculatedInsight(String topic) {
    final now = DateTime.now();
    final curr = _user?.currencySymbol ?? '₹';
    switch (topic) {
      case 'week':
        final consistency = HabitMetrics.periodConsistency(
          _data.habits,
          _data.habitLogs,
          now.subtract(const Duration(days: 6)),
          now,
        );
        final time = TimeMetrics.summarizeRange(
          _data,
          start: now.subtract(const Duration(days: 6)),
          end: now,
          dailyAvailableMinutes: _user?.dailyAvailableMinutes ?? 480,
        );
        final done = _data.tasks.where((t) => t.completed).length;
        final overdue = _data.tasks.where((t) => t.isOverdue).length;
        return [
          '7-DAY CALCULATED SUMMARY (Offline · Not AI):',
          '• Habit consistency: ${consistency == null ? "No scheduled habits recorded" : "${consistency.toStringAsFixed(0)}%"}.',
          '• Tasks: $done/${_data.tasks.length} completed · $overdue overdue.',
          '• Focused time: ${(time.productiveMinutes / 60).toStringAsFixed(1)}h · Distracted: ${(time.distractionMinutes / 60).toStringAsFixed(1)}h.',
          '• Utilisation: ${time.utilizationPercent == null ? "Incomplete (no planned/tracked data)" : "${time.utilizationPercent!.toStringAsFixed(0)}%"}.',
        ].join('\n');
      case 'priorities':
        final open = _data.tasks.where((t) => !t.completed).toList()
          ..sort((a, b) {
            final overdueCmp = (b.isOverdue ? 1 : 0).compareTo(a.isOverdue ? 1 : 0);
            if (overdueCmp != 0) return overdueCmp;
            return b.priority.index.compareTo(a.priority.index);
          });
        final pendingHabits = _data.habits
            .where((h) => h.isScheduledOn(now))
            .where((h) => !_data.habitLogs.any((l) => l.habitId == h.id && l.date == dateKey(now) && l.completed))
            .toList();
        return [
          'TODAY\'S PRIORITIES (Offline · Not AI):',
          if (open.isEmpty)
            '• No pending tasks recorded.'
          else
            ...open.take(5).map((t) => '• Task: ${t.title}${t.isOverdue ? " [OVERDUE]" : ""} (${t.priority.label})'),
          if (pendingHabits.isEmpty)
            '• No remaining scheduled habits for today.'
          else
            ...pendingHabits.take(5).map((h) => '• Habit left today: ${h.title}'),
        ].join('\n');
      case 'goals':
        final incomplete = _data.goals.where((g) => g.status != GoalStatus.completed).toList()
          ..sort((a, b) => a.deadline.compareTo(b.deadline));
        if (incomplete.isEmpty) {
          return _data.goals.isEmpty
              ? 'INCOMPLETE GOALS (Offline · Not AI):\n• No goals recorded yet. Add your first goal in the Goals tab.'
              : 'INCOMPLETE GOALS (Offline · Not AI):\n• All ${_data.goals.length} recorded goal(s) are completed!';
        }
        return [
          'INCOMPLETE GOALS (${incomplete.length} active · Offline · Not AI):',
          ...incomplete.take(6).map(
            (g) => '• ${g.title}: ${g.progressPercent.toStringAsFixed(0)}% (due ${dateKey(g.deadline)})',
          ),
        ].join('\n');
      case 'study':
        final totalHours = _data.courses.fold<double>(0, (sum, c) => sum + c.studyHours);
        if (_data.courses.isEmpty) {
          return 'STUDY & FOCUS (Offline · Not AI):\n• No courses or study records yet. Add subjects in Learning & Career.';
        }
        return [
          'STUDY & FOCUS (${totalHours.toStringAsFixed(1)}h total · Offline · Not AI):',
          ..._data.courses.take(6).map(
            (c) => '• ${c.title}: ${c.progressPercent.toStringAsFixed(0)}% (${c.studyHours.toStringAsFixed(1)}h logged)',
          ),
        ].join('\n');
      case 'finance':
        final fin = FinanceMetrics.summarizeMonth(_data, year: now.year, month: now.month);
        return [
          'THIS MONTH FINANCE (Offline · Not AI):',
          '• Income: ${ReportBuilder.formatInr(fin.income, symbol: curr)}',
          '• Expenses: ${ReportBuilder.formatInr(fin.expenses, symbol: curr)}',
          '• Net Savings: ${ReportBuilder.formatInr(fin.netSavings, symbol: curr)}',
          if (fin.savingsRate != null) '• Savings Rate: ${fin.savingsRate!.toStringAsFixed(1)}%',
          if (fin.budgetUtilization != null) '• Budget Used: ${fin.budgetUtilization!.toStringAsFixed(1)}%',
        ].join('\n');
      default:
        return generateRecordedStatsSummary();
    }
  }

  String generateRecordedStatsSummary() {
    final now = DateTime.now();
    final todayStats = HabitMetrics.dailyStats(_data.habits, _data.habitLogs, now);
    final score = lifeScore;
    final overdue = _data.tasks.where((t) => t.isOverdue).length;
    final doneTasks = _data.tasks.where((t) => t.completed).length;
    final fin = FinanceMetrics.summarizeMonth(_data, year: now.year, month: now.month);
    final time = TimeMetrics.summarizeRange(
      _data,
      start: now.subtract(const Duration(days: 6)),
      end: now,
      dailyAvailableMinutes: _user?.dailyAvailableMinutes ?? 480,
    );
    final curr = _user?.currencySymbol ?? '₹';

    return [
      'CALCULATED RECORDED SUMMARY (not AI-generated):',
      '• Date: ${dateKey(now)}',
      '• Habits today: ${todayStats.completedCount}/${todayStats.scheduledCount} scheduled (${todayStats.completionRate?.round() ?? 0}%).',
      '• Tasks: $doneTasks/${_data.tasks.length} completed · $overdue overdue.',
      '• Goals: ${_data.goals.length} total (${_data.goals.where((g) => g.status == GoalStatus.completed).length} completed).',
      '• 7-day tracked time: ${(time.productiveMinutes / 60).toStringAsFixed(1)}h focused · ${(time.distractionMinutes / 60).toStringAsFixed(1)}h distracted.',
      '• This month finance: Income ${ReportBuilder.formatInr(fin.income, symbol: curr)}, Expenses ${ReportBuilder.formatInr(fin.expenses, symbol: curr)}, Net Savings ${ReportBuilder.formatInr(fin.netSavings, symbol: curr)}.',
      '• Life Score: ${score.score == null ? "Incomplete (no data yet)" : "${score.score!.toStringAsFixed(1)}/100 (${score.isComplete ? "complete" : "incomplete — some pillars lack data"})"}.',
    ].join('\n');
  }
}
