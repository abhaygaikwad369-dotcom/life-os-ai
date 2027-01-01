import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/entities.dart';
import '../models/enums_and_themes.dart';

class HabitDailyStats {
  const HabitDailyStats({
    required this.scheduledCount,
    required this.completedCount,
  });

  final int scheduledCount;
  final int completedCount;

  bool get hasScheduled => scheduledCount > 0;
  double? get completionRate =>
      scheduledCount == 0 ? null : (completedCount / scheduledCount) * 100;
}

class HabitMetrics {
  static bool isCompletedOn(
    List<HabitLog> logs,
    String habitId,
    DateTime date,
  ) {
    final key = dateKey(date);
    return logs.any((l) => l.habitId == habitId && l.date == key && l.completed);
  }

  static HabitDailyStats dailyStats(
    List<Habit> habits,
    List<HabitLog> logs,
    DateTime date,
  ) {
    final scheduled = habits.where((h) => h.isScheduledOn(date)).toList();
    final completed = scheduled
        .where((h) => isCompletedOn(logs, h.id, date))
        .length;
    return HabitDailyStats(
      scheduledCount: scheduled.length,
      completedCount: completed,
    );
  }

  /// Excludes days where the habit was not scheduled.
  static double? periodConsistency(
    List<Habit> habits,
    List<HabitLog> logs,
    DateTime start,
    DateTime end,
  ) {
    var scheduledTotal = 0;
    var completedTotal = 0;
    var day = DateTime(start.year, start.month, start.day);
    final last = DateTime(end.year, end.month, end.day);
    while (!day.isAfter(last)) {
      final s = dailyStats(habits, logs, day);
      scheduledTotal += s.scheduledCount;
      completedTotal += s.completedCount;
      day = day.add(const Duration(days: 1));
    }
    if (scheduledTotal == 0) return null;
    return (completedTotal / scheduledTotal) * 100;
  }

  static double? habitConsistencyLastDays(
    Habit habit,
    List<HabitLog> logs,
    int days, {
    DateTime? asOf,
  }) {
    final now = asOf ?? DateTime.now();
    var scheduled = 0;
    var completed = 0;
    for (var i = 0; i < days; i++) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      if (habit.isScheduledOn(d)) {
        scheduled++;
        if (isCompletedOn(logs, habit.id, d)) completed++;
      }
    }
    if (scheduled == 0) return null;
    return (completed / scheduled) * 100;
  }

  static int currentStreak(
    List<Habit> habits,
    List<HabitLog> logs, {
    DateTime? asOf,
  }) {
    final active = habits.where((h) => h.status == HabitStatus.active).toList();
    if (active.isEmpty) return 0;
    var streak = 0;
    final today = asOf ?? DateTime.now();
    var d = DateTime(today.year, today.month, today.day);
    for (var i = 0; i < 365; i++) {
      final s = dailyStats(active, logs, d);
      if (!s.hasScheduled) {
        d = d.subtract(const Duration(days: 1));
        continue;
      }
      if (s.completedCount == s.scheduledCount) {
        streak++;
      } else if (i == 0 && s.completedCount == 0) {
        // Today hasn't ended yet; check yesterday without breaking streak prematurely.
      } else {
        break;
      }
      d = d.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static int bestStreak(
    List<Habit> habits,
    List<HabitLog> logs, {
    int lookbackDays = 180,
    DateTime? asOf,
  }) {
    final active = habits.where((h) => h.status == HabitStatus.active).toList();
    if (active.isEmpty) return 0;
    final today = asOf ?? DateTime.now();
    var best = 0;
    var current = 0;
    for (var i = lookbackDays; i >= 0; i--) {
      final d = DateTime(today.year, today.month, today.day).subtract(Duration(days: i));
      final s = dailyStats(active, logs, d);
      if (!s.hasScheduled) continue;
      if (s.completedCount == s.scheduledCount) {
        current++;
        if (current > best) best = current;
      } else {
        current = 0;
      }
    }
    return best;
  }

  static int missedToday(List<Habit> habits, List<HabitLog> logs, DateTime date) {
    final s = dailyStats(habits, logs, date);
    return (s.scheduledCount - s.completedCount).clamp(0, s.scheduledCount);
  }
}

class FinanceSummary {
  const FinanceSummary({
    required this.income,
    required this.expenses,
    required this.explicitSavings,
    required this.monthlyBudget,
    required this.categoryExpenses,
    required this.totalDebtRemaining,
    required this.monthlySubscriptions,
    required this.emergencyFundPercent,
    required this.savingsGoalPercent,
    required this.hasTransactions,
  });

  final double income;
  final double expenses;
  final double explicitSavings;
  final double monthlyBudget;
  final Map<String, double> categoryExpenses;
  final double totalDebtRemaining;
  final double monthlySubscriptions;
  final double? emergencyFundPercent;
  final double? savingsGoalPercent;
  final bool hasTransactions;

  double get netSavings => income - expenses;
  double? get savingsRate => income <= 0 ? null : (netSavings / income) * 100;
  double? get budgetUtilization =>
      monthlyBudget <= 0 ? null : (expenses / monthlyBudget) * 100;
}

class FinanceMetrics {
  static FinanceSummary summarizeMonth(
    LifeOsData data, {
    required int year,
    required int month,
  }) {
    final tx = data.transactions
        .where((t) => t.date.year == year && t.date.month == month)
        .toList();
    var income = 0.0;
    var expenses = 0.0;
    var savings = 0.0;
    final byCat = <String, double>{};

    for (final t in tx) {
      switch (t.type) {
        case TransactionType.income:
          income += t.amount;
        case TransactionType.expense:
          expenses += t.amount;
          byCat[t.category] = (byCat[t.category] ?? 0) + t.amount;
        case TransactionType.savings:
          savings += t.amount;
      }
    }

    final totalDebt = data.debts.fold<double>(0, (s, d) => s + d.remainingAmount);
    final subs = data.subscriptions.fold<double>(0, (s, sub) => s + sub.monthlyCost);
    final emTarget = data.financeSettings.emergencyFundTarget;
    final emCurr = data.financeSettings.emergencyFundCurrent;
    final savGoal = data.financeSettings.savingsGoal;
    final currentSavingsBase = savings > 0 ? savings : (income - expenses).clamp(0, double.infinity);

    return FinanceSummary(
      income: income,
      expenses: expenses,
      explicitSavings: savings,
      monthlyBudget: data.financeSettings.monthlyBudget,
      categoryExpenses: byCat,
      totalDebtRemaining: totalDebt,
      monthlySubscriptions: subs,
      emergencyFundPercent:
          emTarget > 0 ? ((emCurr / emTarget) * 100).clamp(0, 100) : null,
      savingsGoalPercent:
          savGoal > 0 ? ((currentSavingsBase / savGoal) * 100).clamp(0, 100) : null,
      hasTransactions: tx.isNotEmpty,
    );
  }
}

class TimeSummary {
  const TimeSummary({
    required this.productiveMinutes,
    required this.distractionMinutes,
    required this.availableMinutes,
    required this.scheduledMinutes,
  });

  final int productiveMinutes;
  final int distractionMinutes;
  final int availableMinutes;
  final int scheduledMinutes;

  double? get utilizationPercent => availableMinutes <= 0
      ? null
      : ((productiveMinutes / availableMinutes) * 100).clamp(0, 100);
}

class TimeMetrics {
  static TimeSummary summarizeRange(
    LifeOsData data, {
    required DateTime start,
    required DateTime end,
    required int dailyAvailableMinutes,
  }) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day, 23, 59, 59);
    final sessions = data.focusSessions.where(
      (f) => !f.recordedAt.isBefore(s) && !f.recordedAt.isAfter(e),
    );
    var productive = 0;
    var distraction = 0;
    for (final f in sessions) {
      if (f.isDistraction) {
        distraction += f.minutes;
      } else {
        productive += f.minutes;
      }
    }
    final scheduledTasks = data.tasks.where((t) {
      if (t.dueDate == null) return false;
      final d = t.dueDate!;
      return !d.isBefore(s) && !d.isAfter(e);
    });
    final scheduledMin =
        scheduledTasks.fold<int>(0, (sum, t) => sum + t.estimatedMinutes);
    final dayCount = (e.difference(s).inDays + 1).clamp(1, 366);

    return TimeSummary(
      productiveMinutes: productive,
      distractionMinutes: distraction,
      availableMinutes: dailyAvailableMinutes * dayCount,
      scheduledMinutes: scheduledMin,
    );
  }
}

class LifeScoreComponent {
  const LifeScoreComponent({
    required this.key,
    required this.label,
    required this.weight,
    required this.score,
    required this.explanation,
  });

  final String key;
  final String label;
  final double weight;
  final double? score; // null means insufficient recorded data
  final String explanation;

  bool get hasData => score != null;
}

class LifeScoreResult {
  const LifeScoreResult({
    required this.components,
    required this.totalWeight,
    required this.recordedWeight,
    required this.score,
    required this.isComplete,
    required this.observations,
  });

  final List<LifeScoreComponent> components;
  final double totalWeight;
  final double recordedWeight;
  final double? score; // Weighted average over recorded components, null if none
  final bool isComplete; // True only when ALL positive-weight pillars have real data
  final List<String> observations;
}

class LifeScoreEngine {
  static LifeScoreResult calculate(
    LifeOsData data, {
    required int dailyAvailableMinutes,
    DateTime? asOf,
  }) {
    final now = asOf ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekAgo = today.subtract(const Duration(days: 6));
    final w = data.scoreWeights;

    // 1. Goals (active + completed)
    final activeOrDoneGoals = data.goals
        .where((g) => g.status == GoalStatus.active || g.status == GoalStatus.completed)
        .toList();
    final double? goalScore = activeOrDoneGoals.isEmpty
        ? null
        : activeOrDoneGoals.fold<double>(0, (s, g) => s + g.progressPercent) /
            activeOrDoneGoals.length;

    // 2. Habits (last 7 days excluding unscheduled days)
    final habitScore = HabitMetrics.periodConsistency(
      data.habits,
      data.habitLogs,
      weekAgo,
      today,
    );

    // 3. Tasks
    final double? taskScore = data.tasks.isEmpty
        ? null
        : (data.tasks.where((t) => t.completed).length / data.tasks.length) * 100;

    // 4. Learning
    final double? learningScore = data.courses.isEmpty
        ? null
        : data.courses.fold<double>(0, (s, c) => s + c.progressPercent) /
            data.courses.length;

    // 5. Time Management (last 7 days)
    final timeSummary = TimeMetrics.summarizeRange(
      data,
      start: weekAgo,
      end: today,
      dailyAvailableMinutes: dailyAvailableMinutes,
    );
    final double? timeScore = (timeSummary.productiveMinutes == 0 &&
            timeSummary.distractionMinutes == 0)
        ? null
        : timeSummary.utilizationPercent;

    // 6. Finance Discipline (current month budget & savings rate)
    final fin = FinanceMetrics.summarizeMonth(data, year: now.year, month: now.month);
    double? finScore;
    String finNote;
    if (!fin.hasTransactions) {
      finScore = null;
      finNote = 'No transactions recorded this month.';
    } else {
      final parts = <double>[];
      if (fin.savingsRate != null) {
        parts.add(((fin.savingsRate! / 30) * 100).clamp(0, 100));
      }
      if (fin.budgetUtilization != null) {
        final over = fin.budgetUtilization! > 100 ? fin.budgetUtilization! - 100 : 0.0;
        parts.add((100.0 - over).clamp(0.0, 100.0).toDouble());
      }
      if (parts.isEmpty) {
        finScore = null;
        finNote = 'Add income or a monthly budget to evaluate financial discipline.';
      } else {
        finScore = parts.reduce((a, b) => a + b) / parts.length;
        finNote =
            'Savings rate ${fin.savingsRate?.toStringAsFixed(1) ?? "N/A"}% · Budget used ${fin.budgetUtilization?.toStringAsFixed(0) ?? "N/A"}%.';
      }
    }

    // 7. Fitness Consistency (last 7 days)
    final fitLogs = data.fitnessEntries.where((f) {
      final d = parseDateKey(f.date);
      return !d.isBefore(weekAgo) && !d.isAfter(today);
    }).toList();
    final double? fitnessScore = fitLogs.isEmpty
        ? null
        : ((fitLogs.where((f) => f.workoutMinutes > 0 || f.isRestDay || f.steps >= 5000).length /
                    7) *
                100)
            .clamp(0, 100);

    final components = [
      LifeScoreComponent(
        key: 'goals',
        label: 'Goals',
        weight: w.goals,
        score: goalScore,
        explanation: goalScore == null
            ? 'No active or completed goals recorded.'
            : 'Average progress across ${activeOrDoneGoals.length} goal(s).',
      ),
      LifeScoreComponent(
        key: 'habits',
        label: 'Habits',
        weight: w.habits,
        score: habitScore,
        explanation: habitScore == null
            ? 'No scheduled habits logged in the past 7 days.'
            : '7-day completion across scheduled habits only.',
      ),
      LifeScoreComponent(
        key: 'tasks',
        label: 'Tasks',
        weight: w.tasks,
        score: taskScore,
        explanation: taskScore == null
            ? 'No tasks recorded yet.'
            : '${data.tasks.where((t) => t.completed).length} of ${data.tasks.length} tasks completed.',
      ),
      LifeScoreComponent(
        key: 'learning',
        label: 'Learning',
        weight: w.learning,
        score: learningScore,
        explanation: learningScore == null
            ? 'No courses or syllabus subjects recorded.'
            : 'Average progress across ${data.courses.length} subject(s).',
      ),
      LifeScoreComponent(
        key: 'time',
        label: 'Time Mgmt.',
        weight: w.timeManagement,
        score: timeScore,
        explanation: timeScore == null
            ? 'No focus or distraction sessions logged in 7 days.'
            : '${(timeSummary.productiveMinutes / 60).toStringAsFixed(1)}h focused · ${(timeSummary.distractionMinutes / 60).toStringAsFixed(1)}h distracted.',
      ),
      LifeScoreComponent(
        key: 'finance',
        label: 'Finance',
        weight: w.finance,
        score: finScore,
        explanation: finNote,
      ),
      LifeScoreComponent(
        key: 'fitness',
        label: 'Fitness',
        weight: w.fitness,
        score: fitnessScore,
        explanation: fitnessScore == null
            ? 'No fitness logs recorded in the past 7 days.'
            : '${fitLogs.length} day(s) logged in the past 7 days.',
      ),
    ];

    final positive = components.where((c) => c.weight > 0).toList();
    final totalW = positive.fold<double>(0, (s, c) => s + c.weight);
    final recorded = positive.where((c) => c.hasData).toList();
    final recordedW = recorded.fold<double>(0, (s, c) => s + c.weight);
    final weightedSum = recorded.fold<double>(0, (s, c) => s + (c.score! * c.weight));

    final isComplete = positive.isNotEmpty && recorded.length == positive.length;
    final double? overall = recordedW > 0 ? (weightedSum / recordedW) : null;

    final observations = <String>[];
    if (recorded.isNotEmpty) {
      final sorted = [...recorded]..sort((a, b) => b.score!.compareTo(a.score!));
      observations.add(
        'Strongest recorded area: ${sorted.first.label} (${sorted.first.score!.round()}%).',
      );
      if (sorted.length > 1) {
        observations.add(
          'Needs attention: ${sorted.last.label} (${sorted.last.score!.round()}%).',
        );
      }
    }
    final overdueCount = data.tasks.where((t) => t.isOverdue).length;
    if (overdueCount > 0) {
      observations.add('$overdueCount overdue task(s) require rescheduling or completion.');
    }
    final missing = positive.where((c) => !c.hasData).map((c) => c.label).toList();
    if (missing.isNotEmpty) {
      observations.add('Score incomplete — missing data for: ${missing.join(', ')}.');
    }

    return LifeScoreResult(
      components: components,
      totalWeight: totalW,
      recordedWeight: recordedW,
      score: overall,
      isComplete: isComplete,
      observations: observations,
    );
  }
}

class ReportBuilder {
  static String formatInr(num value, {String symbol = '₹'}) {
    final f = NumberFormat('#,##,###.##', 'en_IN');
    return '$symbol${f.format(value)}';
  }

  static String buildCsvSummary(LifeOsData data, UserProfile user) {
    final buf = StringBuffer();
    buf.writeln('Section,Title,Category,Status,ProgressOrAmount,DateOrDeadline');
    for (final g in data.goals) {
      buf.writeln(
        'Goal,"${_esc(g.title)}","${_esc(g.category.label)}","${g.status.label}","${g.progressPercent.toStringAsFixed(1)}%","${dateKey(g.deadline)}"',
      );
    }
    for (final h in data.habits) {
      final pct = HabitMetrics.habitConsistencyLastDays(h, data.habitLogs, 30);
      buf.writeln(
        'Habit,"${_esc(h.title)}","${_esc(h.category)}","${h.status.label}","${pct?.toStringAsFixed(1) ?? "N/A"}% (30d)","${dateKey(h.createdAt)}"',
      );
    }
    for (final t in data.tasks) {
      buf.writeln(
        'Task,"${_esc(t.title)}","${t.priority.label}","${t.completed ? "Completed" : "Pending"}","${t.estimatedMinutes}m","${t.dueDate == null ? "" : dateKey(t.dueDate!)}"',
      );
    }
    for (final tx in data.transactions) {
      buf.writeln(
        'Finance,"${_esc(tx.title)}","${_esc(tx.category)}","${tx.type.label}","${user.currencySymbol}${tx.amount.toStringAsFixed(2)}","${dateKey(tx.date)}"',
      );
    }
    for (final c in data.courses) {
      buf.writeln(
        'Learning,"${_esc(c.title)}","${_esc(c.category)}","${c.studyHours.toStringAsFixed(1)}h","${c.progressPercent.toStringAsFixed(1)}%","${c.examDate == null ? "" : dateKey(c.examDate!)}"',
      );
    }
    return buf.toString();
  }

  static String _esc(String s) => s.replaceAll('"', '""');

  static String _pdfSafe(String s) => s
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('·', '|')
      .replaceAll('₹', 'INR ')
      .replaceAll('•', '*');

  static Future<Uint8List> buildPdfReport(
    LifeOsData data,
    UserProfile user,
    LifeScoreResult lifeScore,
  ) async {
    final doc = pw.Document();
    final now = DateTime.now();
    final fin = FinanceMetrics.summarizeMonth(data, year: now.year, month: now.month);
    final currLabel = user.currencySymbol == '₹' ? 'INR ' : user.currencySymbol;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'LIFE OS AI - Performance Report',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      _pdfSafe('Prepared for ${user.name} (${user.email}) | Generated ${dateKey(now)}'),
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                  ],
                ),
                pw.Text(
                  'Developed by Abhay Gaikwad',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Life Performance Index',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            lifeScore.score == null
                ? 'Insufficient recorded data to compute a Life Score.'
                : lifeScore.isComplete
                    ? 'Complete Score: ${lifeScore.score!.toStringAsFixed(1)} / 100'
                    : 'Incomplete Score (recorded pillars only): ${lifeScore.score!.toStringAsFixed(1)} / 100 (${lifeScore.recordedWeight.round()}% of ${lifeScore.totalWeight.round()}% weight recorded)',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: const ['Pillar', 'Weight', 'Score', 'Basis'],
            data: lifeScore.components
                .map(
                  (c) => [
                    _pdfSafe(c.label),
                    '${c.weight.round()}%',
                    c.score == null ? 'Incomplete' : '${c.score!.toStringAsFixed(1)}%',
                    _pdfSafe(c.explanation),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Goals Summary (${data.goals.length})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (data.goals.isEmpty)
            pw.Text('No goals recorded.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Title', 'Category', 'Progress', 'Status', 'Deadline'],
              data: data.goals
                  .map(
                    (g) => [
                      _pdfSafe(g.title),
                      _pdfSafe(g.category.label),
                      '${g.progressPercent.toStringAsFixed(0)}%',
                      g.status.label,
                      dateKey(g.deadline),
                    ],
                  )
                  .toList(),
            ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Monthly Finance Summary (${now.year}-${now.month.toString().padLeft(2, "0")})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            _pdfSafe('Income: $currLabel${fin.income.toStringAsFixed(0)} | Expenses: $currLabel${fin.expenses.toStringAsFixed(0)} | Net Savings: $currLabel${fin.netSavings.toStringAsFixed(0)} | Savings Rate: ${fin.savingsRate?.toStringAsFixed(1) ?? "N/A"}%'),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Observations (Calculated from Recorded Data Only)',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          ...lifeScore.observations.map((o) => pw.Bullet(text: _pdfSafe(o))),
        ],
      ),
    );
    return doc.save();
  }
}
