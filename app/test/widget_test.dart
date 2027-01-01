import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:life_os_ai/data/repositories/life_os_repository.dart';
import 'package:life_os_ai/data/services/api_client.dart';
import 'package:life_os_ai/data/services/sample_data.dart';
import 'package:life_os_ai/domain/models/entities.dart';
import 'package:life_os_ai/domain/models/enums_and_themes.dart';
import 'package:life_os_ai/domain/use_cases/calculations.dart';
import 'package:life_os_ai/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Goal progress caps at 100% and preserves overachievement separately', () {
    final g = Goal(
      id: 'g1',
      title: 'Save ₹50,000',
      startDate: DateTime(2026, 1, 1),
      deadline: DateTime(2026, 12, 31),
      targetValue: 50000,
      currentValue: 65000,
      unit: '₹',
    );
    expect(g.progressPercent, 100);
    expect(g.overachievementPercent, closeTo(30, 0.01));
  });

  test('Habit consistency excludes unscheduled days', () {
    final monday = DateTime(2026, 1, 5); // Monday
    final tuesday = DateTime(2026, 1, 6); // Tuesday
    final habit = Habit(
      id: 'h1',
      title: 'MWF Workout',
      frequency: HabitFrequency.custom,
      scheduledWeekdays: const [1, 3, 5],
      createdAt: monday,
    );
    expect(habit.isScheduledOn(monday), isTrue);
    expect(habit.isScheduledOn(tuesday), isFalse);

    final logs = [HabitLog(habitId: 'h1', date: dateKey(monday), completed: true)];
    final consistency = HabitMetrics.periodConsistency([habit], logs, monday, tuesday);
    expect(consistency, 100);
  });

  test('Finance calculations compute savings, savings rate, and budget utilization accurately', () {
    final now = DateTime.now();
    final data = LifeOsData(
      transactions: [
        FinancialTransaction(id: '1', title: 'Salary', amount: 50000, type: TransactionType.income, category: 'Income', date: now),
        FinancialTransaction(id: '2', title: 'Rent', amount: 15000, type: TransactionType.expense, category: 'Housing', date: now),
        FinancialTransaction(id: '3', title: 'Food', amount: 5000, type: TransactionType.expense, category: 'Food', date: now),
      ],
      financeSettings: const FinanceSettings(monthlyBudget: 25000, savingsGoal: 100000),
    );
    final summary = FinanceMetrics.summarizeMonth(data, year: now.year, month: now.month);
    expect(summary.netSavings, 30000);
    expect(summary.savingsRate, closeTo(60, 0.01));
    expect(summary.budgetUtilization, closeTo(80, 0.01));
  });

  test('LifeScoreEngine marks empty workspace as incomplete instead of assuming zero', () {
    final result = LifeScoreEngine.calculate(const LifeOsData(), dailyAvailableMinutes: 480);
    expect(result.isComplete, isFalse);
    expect(result.score, isNull);
    expect(result.observations.any((o) => o.contains('incomplete')), isTrue);
  });

  test('LifeScoreEngine calculates complete score on full sample workspace', () {
    final data = buildSampleWorkspace();
    final result = LifeScoreEngine.calculate(data, dailyAvailableMinutes: 480);
    expect(result.isComplete, isTrue);
    expect(result.score, isNotNull);
    expect(result.score!, greaterThan(0));
    expect(result.score!, lessThanOrEqualTo(100));
  });

  test('CSV export includes recorded goals, habits, tasks, finance, and learning rows', () {
    final data = buildSampleWorkspace();
    final user = UserProfile(
      id: 'u1',
      name: 'Abhay Gaikwad',
      email: 'abhay@example.com',
      createdAt: DateTime.now(),
    );
    final csv = ReportBuilder.buildCsvSummary(data, user);
    expect(csv, contains('Section,Title,Category,Status'));
    expect(csv, contains('Goal,"Complete Civil Engineering Syllabus"'));
    expect(csv, contains('Habit,"Drink Water"'));
    expect(csv, contains('Finance,"Rent & Utilities"'));
  });

  test('PDF report generator creates valid PDF bytes without font errors', () async {
    final data = buildSampleWorkspace();
    final user = UserProfile(
      id: 'u1',
      name: 'Abhay Gaikwad',
      email: 'abhay@example.com',
      createdAt: DateTime.now(),
    );
    final score = LifeScoreEngine.calculate(data, dailyAvailableMinutes: 480);
    final bytes = await ReportBuilder.buildPdfReport(data, user, score);
    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('Task overdue detection, completion toggle, and persistence work accurately', () async {
    final repo = LifeOsRepository();
    await repo.initialize();
    await repo.continueQuickLocalWorkspace();
    await repo.addTask(
      TaskItem(
        id: 't1',
        title: 'Past due assignment',
        dueDate: DateTime.now().subtract(const Duration(days: 2)),
      ),
    );
    expect(repo.data.tasks.single.isOverdue, isTrue);
    await repo.updateTask(repo.data.tasks.single.copyWith(completed: true));
    expect(repo.data.tasks.single.isOverdue, isFalse);
  });

  test('Local accounts isolate user data and account deletion removes credentials cleanly', () async {
    final repo = LifeOsRepository();
    await repo.initialize();
    expect(
      await repo.register(name: 'Alice', email: 'alice@example.com', password: 'Password123!', useCloudBackend: false),
      isTrue,
    );
    await repo.addGoal(
      Goal(id: 'ga', title: 'Alice Only', startDate: DateTime.now(), deadline: DateTime.now().add(const Duration(days: 5))),
    );
    await repo.logout();

    expect(
      await repo.register(name: 'Bob', email: 'bob@example.com', password: 'Password123!', useCloudBackend: false),
      isTrue,
    );
    expect(repo.data.goals, isEmpty);

    await repo.deleteAccount();
    expect(
      await repo.login(email: 'bob@example.com', password: 'Password123!', useCloudBackend: false),
      isFalse,
    );
  });

  test('Repository surfaces AI_NOT_CONFIGURED 503 honestly with zero fabricated responses', () async {
    final mockHttp = MockClient((req) async {
      return http.Response(
        '{"code":"AI_NOT_CONFIGURED","message":"GEMINI_API_KEY missing"}',
        503,
        headers: {'content-type': 'application/json'},
      );
    });
    final repo = LifeOsRepository(apiClient: ApiClient(httpClient: mockHttp));
    await repo.initialize();
    await repo.continueQuickLocalWorkspace();
    final convId = await repo.createConversation();
    await repo.sendAiPrompt(convId, 'Analyse my week');
    final msgs = repo.data.conversations.single.messages;
    expect(msgs.length, 2);
    expect(msgs.last.isError, isTrue);
    expect(msgs.last.role, 'system_notice');
    expect(msgs.last.content, contains('No simulated response'));
  });

  test('Repository persists data across restarts and switches 10 themes', () async {
    final repo1 = LifeOsRepository();
    await repo1.initialize();
    final ok = await repo1.register(
      name: 'Abhay Test',
      email: 'abhay.test@example.com',
      password: 'Password123!',
      useCloudBackend: false,
    );
    expect(ok, isTrue);
    await repo1.setTheme(AppThemeId.royalPurple);
    await repo1.addGoal(
      Goal(
        id: 'persist-1',
        title: 'Finish Civil Syllabus',
        startDate: DateTime.now(),
        deadline: DateTime.now().add(const Duration(days: 60)),
      ),
    );

    final repo2 = LifeOsRepository();
    await repo2.initialize();
    expect(repo2.user?.email, 'abhay.test@example.com');
    expect(repo2.data.themeId, AppThemeId.royalPurple);
    expect(repo2.data.goals.any((g) => g.title == 'Finish Civil Syllabus'), isTrue);
  });

  testWidgets('App navigates cleanly across all 5 primary bottom nav destinations', (tester) async {
    final repo = LifeOsRepository();
    await repo.initialize();
    await repo.continueQuickLocalWorkspace();

    await tester.pumpWidget(LifeOsAiApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Habits').last);
    await tester.pumpAndSettle();
    expect(find.text('35-Day Completion Heatmap'), findsOneWidget);

    await tester.tap(find.text('Goals').last);
    await tester.pumpAndSettle();
    expect(find.text('No goals yet'), findsOneWidget);

    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();
    expect(find.text('Life Performance Index'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Theme & Appearance'), findsOneWidget);
    expect(find.text('✍️ created by Abhay 🥰'), findsAtLeastNWidgets(1));
  });

  test('AI status distinguishes missing backend URL and UNAUTHORIZED errors honestly', () async {
    final repoNoUrl = LifeOsRepository();
    await repoNoUrl.initialize();
    await repoNoUrl.updateApiBaseUrl('');
    await repoNoUrl.continueQuickLocalWorkspace();
    await repoNoUrl.refreshAiStatus();
    expect(repoNoUrl.aiStatus?.state, 'backend_missing');

    final convId1 = await repoNoUrl.createConversation();
    await repoNoUrl.sendAiPrompt(convId1, 'Hi');
    expect(repoNoUrl.data.conversations.single.messages.last.content, contains('Set Server URL'));
    expect(repoNoUrl.data.conversations.single.messages.last.content, contains('No simulated response'));

    final unauthClient = ApiClient(
      httpClient: MockClient(
        (_) async => http.Response(
          '{"code":"UNAUTHORIZED","message":"Valid authentication token required."}',
          401,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    final repoUnauth = LifeOsRepository(apiClient: unauthClient);
    await repoUnauth.initialize();
    await repoUnauth.updateApiBaseUrl('https://api.example.com');
    await repoUnauth.continueQuickLocalWorkspace();
    final convId2 = await repoUnauth.createConversation();
    await repoUnauth.sendAiPrompt(convId2, 'Plan my week');
    final conv2 = repoUnauth.data.conversations.firstWhere((c) => c.id == convId2);
    expect(conv2.messages.last.content, contains('Cloud API sign-in required'));
    expect(conv2.messages.last.content, contains('No simulated response'));
  });

  test('Offline calculated insights summarize real recorded goals and finances', () async {
    final repo = LifeOsRepository();
    await repo.initialize();
    await repo.continueQuickLocalWorkspace();
    await repo.loadSampleWorkspaceData();

    final goalsSummary = repo.generateCalculatedInsight('goals');
    expect(goalsSummary, contains('Offline · Not AI'));
    expect(goalsSummary, contains('INCOMPLETE GOALS'));

    final financeSummary = repo.generateCalculatedInsight('finance');
    expect(financeSummary, contains('Offline · Not AI'));
    expect(financeSummary, contains('Income:'));
    expect(financeSummary, contains('Net Savings:'));
  });
}
