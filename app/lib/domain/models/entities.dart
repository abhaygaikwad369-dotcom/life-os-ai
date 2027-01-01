import 'enums_and_themes.dart';

String dateKey(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return DateTime.now();
  return DateTime(
    int.tryParse(parts[0]) ?? DateTime.now().year,
    int.tryParse(parts[1]) ?? DateTime.now().month,
    int.tryParse(parts[2]) ?? DateTime.now().day,
  );
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.bio = '',
    this.plan = SubscriptionPlan.free,
    this.currencySymbol = '₹',
    this.dailyAvailableMinutes = 480,
    this.emailVerified = false,
    this.showDailyQuote = true,
    this.authMode = AuthMode.localDevice,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String bio;
  final SubscriptionPlan plan;
  final String currencySymbol;
  final int dailyAvailableMinutes;
  final bool emailVerified;
  final bool showDailyQuote;
  final AuthMode authMode;
  final DateTime createdAt;

  UserProfile copyWith({
    String? name,
    String? email,
    String? bio,
    SubscriptionPlan? plan,
    String? currencySymbol,
    int? dailyAvailableMinutes,
    bool? emailVerified,
    bool? showDailyQuote,
    AuthMode? authMode,
  }) => UserProfile(
    id: id,
    name: name ?? this.name,
    email: email ?? this.email,
    bio: bio ?? this.bio,
    plan: plan ?? this.plan,
    currencySymbol: currencySymbol ?? this.currencySymbol,
    dailyAvailableMinutes: dailyAvailableMinutes ?? this.dailyAvailableMinutes,
    emailVerified: emailVerified ?? this.emailVerified,
    showDailyQuote: showDailyQuote ?? this.showDailyQuote,
    authMode: authMode ?? this.authMode,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'bio': bio,
    'plan': plan.id,
    'currencySymbol': currencySymbol,
    'dailyAvailableMinutes': dailyAvailableMinutes,
    'emailVerified': emailVerified,
    'showDailyQuote': showDailyQuote,
    'authMode': authMode.id,
    'createdAt': createdAt.toIso8601String(),
  };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    id: j['id'] as String? ?? 'user',
    name: j['name'] as String? ?? 'User',
    email: j['email'] as String? ?? '',
    bio: j['bio'] as String? ?? '',
    plan: SubscriptionPlan.fromId(j['plan'] as String?),
    currencySymbol: j['currencySymbol'] as String? ?? '₹',
    dailyAvailableMinutes: (j['dailyAvailableMinutes'] as num?)?.toInt() ?? 480,
    emailVerified: j['emailVerified'] as bool? ?? false,
    showDailyQuote: j['showDailyQuote'] as bool? ?? true,
    authMode: (j['authMode'] == 'cloud') ? AuthMode.cloudBackend : AuthMode.localDevice,
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class GoalMilestone {
  const GoalMilestone({
    required this.id,
    required this.title,
    this.completed = false,
    this.dueDate,
  });

  final String id;
  final String title;
  final bool completed;
  final DateTime? dueDate;

  GoalMilestone copyWith({String? title, bool? completed, DateTime? dueDate}) =>
      GoalMilestone(
        id: id,
        title: title ?? this.title,
        completed: completed ?? this.completed,
        dueDate: dueDate ?? this.dueDate,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'completed': completed,
    'dueDate': dueDate?.toIso8601String(),
  };

  factory GoalMilestone.fromJson(Map<String, dynamic> j) => GoalMilestone(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    completed: j['completed'] as bool? ?? false,
    dueDate: DateTime.tryParse(j['dueDate'] as String? ?? ''),
  );
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    this.description = '',
    this.category = GoalCategory.personalDevelopment,
    this.horizon = GoalHorizon.quarterly,
    required this.startDate,
    required this.deadline,
    this.priority = PriorityLevel.medium,
    this.targetValue = 100,
    this.currentValue = 0,
    this.unit = '%',
    this.isBinary = false,
    this.milestones = const [],
    this.status = GoalStatus.active,
    this.notes = '',
    this.attachments = const [],
  });

  final String id;
  final String title;
  final String description;
  final GoalCategory category;
  final GoalHorizon horizon;
  final DateTime startDate;
  final DateTime deadline;
  final PriorityLevel priority;
  final double targetValue;
  final double currentValue;
  final String unit;
  final bool isBinary;
  final List<GoalMilestone> milestones;
  final GoalStatus status;
  final String notes;
  final List<String> attachments;

  double get rawProgressPercent {
    if (isBinary) {
      if (milestones.isEmpty) return status == GoalStatus.completed ? 100 : 0;
      final done = milestones.where((m) => m.completed).length;
      return (done / milestones.length) * 100;
    }
    if (targetValue <= 0) return 0;
    return (currentValue / targetValue) * 100;
  }

  double get progressPercent => rawProgressPercent.clamp(0, 100);
  double get overachievementPercent =>
      rawProgressPercent > 100 ? rawProgressPercent - 100 : 0;

  Goal copyWith({
    String? title,
    String? description,
    GoalCategory? category,
    GoalHorizon? horizon,
    DateTime? startDate,
    DateTime? deadline,
    PriorityLevel? priority,
    double? targetValue,
    double? currentValue,
    String? unit,
    bool? isBinary,
    List<GoalMilestone>? milestones,
    GoalStatus? status,
    String? notes,
    List<String>? attachments,
  }) => Goal(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    horizon: horizon ?? this.horizon,
    startDate: startDate ?? this.startDate,
    deadline: deadline ?? this.deadline,
    priority: priority ?? this.priority,
    targetValue: targetValue ?? this.targetValue,
    currentValue: currentValue ?? this.currentValue,
    unit: unit ?? this.unit,
    isBinary: isBinary ?? this.isBinary,
    milestones: milestones ?? this.milestones,
    status: status ?? this.status,
    notes: notes ?? this.notes,
    attachments: attachments ?? this.attachments,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category.id,
    'horizon': horizon.id,
    'startDate': startDate.toIso8601String(),
    'deadline': deadline.toIso8601String(),
    'priority': priority.id,
    'targetValue': targetValue,
    'currentValue': currentValue,
    'unit': unit,
    'isBinary': isBinary,
    'milestones': milestones.map((m) => m.toJson()).toList(),
    'status': status.id,
    'notes': notes,
    'attachments': attachments,
  };

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    description: j['description'] as String? ?? '',
    category: GoalCategory.fromId(j['category'] as String?),
    horizon: GoalHorizon.fromId(j['horizon'] as String?),
    startDate: DateTime.tryParse(j['startDate'] as String? ?? '') ?? DateTime.now(),
    deadline: DateTime.tryParse(j['deadline'] as String? ?? '') ??
        DateTime.now().add(const Duration(days: 30)),
    priority: PriorityLevel.fromId(j['priority'] as String?),
    targetValue: (j['targetValue'] as num?)?.toDouble() ?? 100,
    currentValue: (j['currentValue'] as num?)?.toDouble() ?? 0,
    unit: j['unit'] as String? ?? '%',
    isBinary: j['isBinary'] as bool? ?? false,
    milestones: (j['milestones'] as List<dynamic>? ?? [])
        .map((e) => GoalMilestone.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    status: GoalStatus.fromId(j['status'] as String?),
    notes: j['notes'] as String? ?? '',
    attachments: (j['attachments'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
  );
}

class Habit {
  const Habit({
    required this.id,
    required this.title,
    this.category = 'Health',
    this.frequency = HabitFrequency.daily,
    this.polarity = HabitPolarity.positive,
    this.scheduledWeekdays = const [1, 2, 3, 4, 5, 6, 7], // 1=Mon .. 7=Sun
    this.targetText = '1 time',
    this.reminderTime = '',
    this.status = HabitStatus.active,
    this.iconKey = 'check',
    required this.createdAt,
  });

  final String id;
  final String title;
  final String category;
  final HabitFrequency frequency;
  final HabitPolarity polarity;
  final List<int> scheduledWeekdays;
  final String targetText;
  final String reminderTime;
  final HabitStatus status;
  final String iconKey;
  final DateTime createdAt;

  bool isScheduledOn(DateTime date) {
    if (status != HabitStatus.active) return false;
    final dayStart = DateTime(date.year, date.month, date.day);
    final createdStart = DateTime(createdAt.year, createdAt.month, createdAt.day);
    if (dayStart.isBefore(createdStart)) return false;
    if (frequency == HabitFrequency.daily) return true;
    if (frequency == HabitFrequency.custom || frequency == HabitFrequency.weekly) {
      return scheduledWeekdays.contains(date.weekday);
    }
    // Monthly habits scheduled on the day matching createdAt.day (or last day of month)
    final targetDay = createdAt.day.clamp(1, 28);
    return date.day == targetDay;
  }

  Habit copyWith({
    String? title,
    String? category,
    HabitFrequency? frequency,
    HabitPolarity? polarity,
    List<int>? scheduledWeekdays,
    String? targetText,
    String? reminderTime,
    HabitStatus? status,
    String? iconKey,
  }) => Habit(
    id: id,
    title: title ?? this.title,
    category: category ?? this.category,
    frequency: frequency ?? this.frequency,
    polarity: polarity ?? this.polarity,
    scheduledWeekdays: scheduledWeekdays ?? this.scheduledWeekdays,
    targetText: targetText ?? this.targetText,
    reminderTime: reminderTime ?? this.reminderTime,
    status: status ?? this.status,
    iconKey: iconKey ?? this.iconKey,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'frequency': frequency.id,
    'polarity': polarity.id,
    'scheduledWeekdays': scheduledWeekdays,
    'targetText': targetText,
    'reminderTime': reminderTime,
    'status': status.id,
    'iconKey': iconKey,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    category: j['category'] as String? ?? 'Health',
    frequency: HabitFrequency.fromId(j['frequency'] as String?),
    polarity: HabitPolarity.fromId(j['polarity'] as String?),
    scheduledWeekdays: (j['scheduledWeekdays'] as List<dynamic>? ?? [1, 2, 3, 4, 5, 6, 7])
        .map((e) => (e as num).toInt())
        .toList(),
    targetText: j['targetText'] as String? ?? '1 time',
    reminderTime: j['reminderTime'] as String? ?? '',
    status: HabitStatus.fromId(j['status'] as String?),
    iconKey: j['iconKey'] as String? ?? 'check',
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class HabitLog {
  const HabitLog({
    required this.habitId,
    required this.date, // YYYY-MM-DD
    this.completed = true,
    this.note = '',
  });

  final String habitId;
  final String date;
  final bool completed;
  final String note;

  Map<String, dynamic> toJson() => {
    'habitId': habitId,
    'date': date,
    'completed': completed,
    'note': note,
  };

  factory HabitLog.fromJson(Map<String, dynamic> j) => HabitLog(
    habitId: j['habitId'] as String,
    date: j['date'] as String,
    completed: j['completed'] as bool? ?? true,
    note: j['note'] as String? ?? '',
  );
}

class SubTask {
  const SubTask({required this.id, required this.title, this.done = false});
  final String id;
  final String title;
  final bool done;

  SubTask copyWith({String? title, bool? done}) =>
      SubTask(id: id, title: title ?? this.title, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done};
  factory SubTask.fromJson(Map<String, dynamic> j) => SubTask(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    done: j['done'] as bool? ?? false,
  );
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    this.description = '',
    this.dueDate,
    this.startHour,
    this.estimatedMinutes = 30,
    this.priority = PriorityLevel.medium,
    this.completed = false,
    this.completedAt,
    this.isTopPriority = false,
    this.recurring = 'None',
    this.goalId,
    this.projectId,
    this.subtasks = const [],
  });

  final String id;
  final String title;
  final String description;
  final DateTime? dueDate;
  final int? startHour;
  final int estimatedMinutes;
  final PriorityLevel priority;
  final bool completed;
  final DateTime? completedAt;
  final bool isTopPriority;
  final String recurring;
  final String? goalId;
  final String? projectId;
  final List<SubTask> subtasks;

  bool get isOverdue {
    if (completed || dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isBefore(today);
  }

  TaskItem copyWith({
    String? title,
    String? description,
    DateTime? dueDate,
    int? startHour,
    int? estimatedMinutes,
    PriorityLevel? priority,
    bool? completed,
    DateTime? completedAt,
    bool? isTopPriority,
    String? recurring,
    String? goalId,
    String? projectId,
    List<SubTask>? subtasks,
  }) => TaskItem(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    dueDate: dueDate ?? this.dueDate,
    startHour: startHour ?? this.startHour,
    estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
    priority: priority ?? this.priority,
    completed: completed ?? this.completed,
    completedAt: completedAt ?? this.completedAt,
    isTopPriority: isTopPriority ?? this.isTopPriority,
    recurring: recurring ?? this.recurring,
    goalId: goalId ?? this.goalId,
    projectId: projectId ?? this.projectId,
    subtasks: subtasks ?? this.subtasks,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'dueDate': dueDate?.toIso8601String(),
    'startHour': startHour,
    'estimatedMinutes': estimatedMinutes,
    'priority': priority.id,
    'completed': completed,
    'completedAt': completedAt?.toIso8601String(),
    'isTopPriority': isTopPriority,
    'recurring': recurring,
    'goalId': goalId,
    'projectId': projectId,
    'subtasks': subtasks.map((s) => s.toJson()).toList(),
  };

  factory TaskItem.fromJson(Map<String, dynamic> j) => TaskItem(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    description: j['description'] as String? ?? '',
    dueDate: DateTime.tryParse(j['dueDate'] as String? ?? ''),
    startHour: (j['startHour'] as num?)?.toInt(),
    estimatedMinutes: (j['estimatedMinutes'] as num?)?.toInt() ?? 30,
    priority: PriorityLevel.fromId(j['priority'] as String?),
    completed: j['completed'] as bool? ?? false,
    completedAt: DateTime.tryParse(j['completedAt'] as String? ?? ''),
    isTopPriority: j['isTopPriority'] as bool? ?? false,
    recurring: j['recurring'] as String? ?? 'None',
    goalId: j['goalId'] as String?,
    projectId: j['projectId'] as String?,
    subtasks: (j['subtasks'] as List<dynamic>? ?? [])
        .map((e) => SubTask.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class FocusSession {
  const FocusSession({
    required this.id,
    required this.label,
    required this.minutes,
    required this.recordedAt,
    this.isDistraction = false,
    this.source = 'manual',
  });

  final String id;
  final String label;
  final int minutes;
  final DateTime recordedAt;
  final bool isDistraction;
  final String source; // scheduled | manual | verified_integration

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'minutes': minutes,
    'recordedAt': recordedAt.toIso8601String(),
    'isDistraction': isDistraction,
    'source': source,
  };

  factory FocusSession.fromJson(Map<String, dynamic> j) => FocusSession(
    id: j['id'] as String,
    label: j['label'] as String? ?? 'Focus',
    minutes: (j['minutes'] as num?)?.toInt() ?? 25,
    recordedAt: DateTime.tryParse(j['recordedAt'] as String? ?? '') ?? DateTime.now(),
    isDistraction: j['isDistraction'] as bool? ?? false,
    source: j['source'] as String? ?? 'manual',
  );
}

class FinancialTransaction {
  const FinancialTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.note = '',
  });

  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final String category;
  final DateTime date;
  final String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'type': type.id,
    'category': category,
    'date': date.toIso8601String(),
    'note': note,
  };

  factory FinancialTransaction.fromJson(Map<String, dynamic> j) =>
      FinancialTransaction(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        type: TransactionType.fromId(j['type'] as String?),
        category: j['category'] as String? ?? 'General',
        date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
        note: j['note'] as String? ?? '',
      );
}

class DebtRecord {
  const DebtRecord({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.remainingAmount,
    this.dueDate,
  });

  final String id;
  final String name;
  final double totalAmount;
  final double remainingAmount;
  final DateTime? dueDate;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'totalAmount': totalAmount,
    'remainingAmount': remainingAmount,
    'dueDate': dueDate?.toIso8601String(),
  };

  factory DebtRecord.fromJson(Map<String, dynamic> j) => DebtRecord(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    totalAmount: (j['totalAmount'] as num?)?.toDouble() ?? 0,
    remainingAmount: (j['remainingAmount'] as num?)?.toDouble() ?? 0,
    dueDate: DateTime.tryParse(j['dueDate'] as String? ?? ''),
  );
}

class SubscriptionRecord {
  const SubscriptionRecord({
    required this.id,
    required this.name,
    required this.monthlyCost,
    required this.renewalDay,
  });

  final String id;
  final String name;
  final double monthlyCost;
  final int renewalDay;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'monthlyCost': monthlyCost,
    'renewalDay': renewalDay,
  };

  factory SubscriptionRecord.fromJson(Map<String, dynamic> j) =>
      SubscriptionRecord(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        monthlyCost: (j['monthlyCost'] as num?)?.toDouble() ?? 0,
        renewalDay: (j['renewalDay'] as num?)?.toInt() ?? 1,
      );
}

class FinanceSettings {
  const FinanceSettings({
    this.monthlyBudget = 0,
    this.savingsGoal = 0,
    this.emergencyFundTarget = 0,
    this.emergencyFundCurrent = 0,
  });

  final double monthlyBudget;
  final double savingsGoal;
  final double emergencyFundTarget;
  final double emergencyFundCurrent;

  FinanceSettings copyWith({
    double? monthlyBudget,
    double? savingsGoal,
    double? emergencyFundTarget,
    double? emergencyFundCurrent,
  }) => FinanceSettings(
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
    savingsGoal: savingsGoal ?? this.savingsGoal,
    emergencyFundTarget: emergencyFundTarget ?? this.emergencyFundTarget,
    emergencyFundCurrent: emergencyFundCurrent ?? this.emergencyFundCurrent,
  );

  Map<String, dynamic> toJson() => {
    'monthlyBudget': monthlyBudget,
    'savingsGoal': savingsGoal,
    'emergencyFundTarget': emergencyFundTarget,
    'emergencyFundCurrent': emergencyFundCurrent,
  };

  factory FinanceSettings.fromJson(Map<String, dynamic> j) => FinanceSettings(
    monthlyBudget: (j['monthlyBudget'] as num?)?.toDouble() ?? 0,
    savingsGoal: (j['savingsGoal'] as num?)?.toDouble() ?? 0,
    emergencyFundTarget: (j['emergencyFundTarget'] as num?)?.toDouble() ?? 0,
    emergencyFundCurrent: (j['emergencyFundCurrent'] as num?)?.toDouble() ?? 0,
  );
}

class LearningCourse {
  const LearningCourse({
    required this.id,
    required this.title,
    this.category = 'Civil Engineering',
    this.totalLessons = 10,
    this.completedLessons = 0,
    this.studyHours = 0,
    this.examDate,
    this.syllabusTopics = const [],
    this.notes = '',
  });

  final String id;
  final String title;
  final String category;
  final int totalLessons;
  final int completedLessons;
  final double studyHours;
  final DateTime? examDate;
  final List<SubTask> syllabusTopics;
  final String notes;

  double get progressPercent {
    if (syllabusTopics.isNotEmpty) {
      final done = syllabusTopics.where((t) => t.done).length;
      return (done / syllabusTopics.length) * 100;
    }
    if (totalLessons <= 0) return 0;
    return ((completedLessons / totalLessons) * 100).clamp(0, 100);
  }

  LearningCourse copyWith({
    String? title,
    String? category,
    int? totalLessons,
    int? completedLessons,
    double? studyHours,
    DateTime? examDate,
    List<SubTask>? syllabusTopics,
    String? notes,
  }) => LearningCourse(
    id: id,
    title: title ?? this.title,
    category: category ?? this.category,
    totalLessons: totalLessons ?? this.totalLessons,
    completedLessons: completedLessons ?? this.completedLessons,
    studyHours: studyHours ?? this.studyHours,
    examDate: examDate ?? this.examDate,
    syllabusTopics: syllabusTopics ?? this.syllabusTopics,
    notes: notes ?? this.notes,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'totalLessons': totalLessons,
    'completedLessons': completedLessons,
    'studyHours': studyHours,
    'examDate': examDate?.toIso8601String(),
    'syllabusTopics': syllabusTopics.map((s) => s.toJson()).toList(),
    'notes': notes,
  };

  factory LearningCourse.fromJson(Map<String, dynamic> j) => LearningCourse(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    category: j['category'] as String? ?? 'General',
    totalLessons: (j['totalLessons'] as num?)?.toInt() ?? 10,
    completedLessons: (j['completedLessons'] as num?)?.toInt() ?? 0,
    studyHours: (j['studyHours'] as num?)?.toDouble() ?? 0,
    examDate: DateTime.tryParse(j['examDate'] as String? ?? ''),
    syllabusTopics: (j['syllabusTopics'] as List<dynamic>? ?? [])
        .map((e) => SubTask.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    notes: j['notes'] as String? ?? '',
  );
}

class MockTestScore {
  const MockTestScore({
    required this.id,
    required this.subject,
    required this.score,
    required this.maxScore,
    required this.date,
  });

  final String id;
  final String subject;
  final double score;
  final double maxScore;
  final DateTime date;

  double get percent => maxScore <= 0 ? 0 : (score / maxScore) * 100;

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject': subject,
    'score': score,
    'maxScore': maxScore,
    'date': date.toIso8601String(),
  };

  factory MockTestScore.fromJson(Map<String, dynamic> j) => MockTestScore(
    id: j['id'] as String,
    subject: j['subject'] as String? ?? '',
    score: (j['score'] as num?)?.toDouble() ?? 0,
    maxScore: (j['maxScore'] as num?)?.toDouble() ?? 100,
    date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
  );
}

class JobApplication {
  const JobApplication({
    required this.id,
    required this.company,
    required this.role,
    this.status = 'Applied',
    required this.appliedDate,
    this.notes = '',
  });

  final String id;
  final String company;
  final String role;
  final String status; // Wishlist | Applied | Interview | Offer | Rejected
  final DateTime appliedDate;
  final String notes;

  JobApplication copyWith({String? status, String? notes}) => JobApplication(
    id: id,
    company: company,
    role: role,
    status: status ?? this.status,
    appliedDate: appliedDate,
    notes: notes ?? this.notes,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'company': company,
    'role': role,
    'status': status,
    'appliedDate': appliedDate.toIso8601String(),
    'notes': notes,
  };

  factory JobApplication.fromJson(Map<String, dynamic> j) => JobApplication(
    id: j['id'] as String,
    company: j['company'] as String? ?? '',
    role: j['role'] as String? ?? '',
    status: j['status'] as String? ?? 'Applied',
    appliedDate: DateTime.tryParse(j['appliedDate'] as String? ?? '') ?? DateTime.now(),
    notes: j['notes'] as String? ?? '',
  );
}

class FitnessEntry {
  const FitnessEntry({
    required this.id,
    required this.date, // YYYY-MM-DD
    this.workoutType = '',
    this.workoutMinutes = 0,
    this.waterLiters = 0,
    this.sleepHours = 0,
    this.steps = 0,
    this.weightKg,
    this.isRestDay = false,
    this.notes = '',
  });

  final String id;
  final String date;
  final String workoutType;
  final int workoutMinutes;
  final double waterLiters;
  final double sleepHours;
  final int steps;
  final double? weightKg;
  final bool isRestDay;
  final String notes;

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'workoutType': workoutType,
    'workoutMinutes': workoutMinutes,
    'waterLiters': waterLiters,
    'sleepHours': sleepHours,
    'steps': steps,
    'weightKg': weightKg,
    'isRestDay': isRestDay,
    'notes': notes,
  };

  factory FitnessEntry.fromJson(Map<String, dynamic> j) => FitnessEntry(
    id: j['id'] as String,
    date: j['date'] as String? ?? dateKey(DateTime.now()),
    workoutType: j['workoutType'] as String? ?? '',
    workoutMinutes: (j['workoutMinutes'] as num?)?.toInt() ?? 0,
    waterLiters: (j['waterLiters'] as num?)?.toDouble() ?? 0,
    sleepHours: (j['sleepHours'] as num?)?.toDouble() ?? 0,
    steps: (j['steps'] as num?)?.toInt() ?? 0,
    weightKg: (j['weightKg'] as num?)?.toDouble(),
    isRestDay: j['isRestDay'] as bool? ?? false,
    notes: j['notes'] as String? ?? '',
  );
}

class JournalNote {
  const JournalNote({
    required this.id,
    required this.title,
    required this.content,
    this.type = NoteType.dailyJournal,
    this.category = 'Personal',
    this.tags = const [],
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String content;
  final NoteType type;
  final String category;
  final List<String> tags;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  JournalNote copyWith({
    String? title,
    String? content,
    NoteType? type,
    String? category,
    List<String>? tags,
    bool? isFavorite,
    DateTime? updatedAt,
  }) => JournalNote(
    id: id,
    title: title ?? this.title,
    content: content ?? this.content,
    type: type ?? this.type,
    category: category ?? this.category,
    tags: tags ?? this.tags,
    isFavorite: isFavorite ?? this.isFavorite,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'type': type.id,
    'category': category,
    'tags': tags,
    'isFavorite': isFavorite,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory JournalNote.fromJson(Map<String, dynamic> j) => JournalNote(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    content: j['content'] as String? ?? '',
    type: NoteType.fromId(j['type'] as String?),
    category: j['category'] as String? ?? 'Personal',
    tags: (j['tags'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
    isFavorite: j['isFavorite'] as bool? ?? false,
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class ProjectItem {
  const ProjectItem({
    required this.id,
    required this.name,
    this.description = '',
    required this.startDate,
    this.endDate,
    this.status = ProjectStatus.planning,
    this.priority = PriorityLevel.medium,
    this.budget = 0,
    this.milestones = const [],
    this.notes = '',
  });

  final String id;
  final String name;
  final String description;
  final DateTime startDate;
  final DateTime? endDate;
  final ProjectStatus status;
  final PriorityLevel priority;
  final double budget;
  final List<GoalMilestone> milestones;
  final String notes;

  double get progressPercent {
    if (milestones.isEmpty) {
      return switch (status) {
        ProjectStatus.completed => 100,
        ProjectStatus.review => 85,
        ProjectStatus.active => 40,
        _ => 0,
      };
    }
    return (milestones.where((m) => m.completed).length / milestones.length) * 100;
  }

  ProjectItem copyWith({
    String? name,
    String? description,
    DateTime? endDate,
    ProjectStatus? status,
    PriorityLevel? priority,
    double? budget,
    List<GoalMilestone>? milestones,
    String? notes,
  }) => ProjectItem(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    startDate: startDate,
    endDate: endDate ?? this.endDate,
    status: status ?? this.status,
    priority: priority ?? this.priority,
    budget: budget ?? this.budget,
    milestones: milestones ?? this.milestones,
    notes: notes ?? this.notes,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate?.toIso8601String(),
    'status': status.id,
    'priority': priority.id,
    'budget': budget,
    'milestones': milestones.map((m) => m.toJson()).toList(),
    'notes': notes,
  };

  factory ProjectItem.fromJson(Map<String, dynamic> j) => ProjectItem(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    description: j['description'] as String? ?? '',
    startDate: DateTime.tryParse(j['startDate'] as String? ?? '') ?? DateTime.now(),
    endDate: DateTime.tryParse(j['endDate'] as String? ?? ''),
    status: ProjectStatus.fromId(j['status'] as String?),
    priority: PriorityLevel.fromId(j['priority'] as String?),
    budget: (j['budget'] as num?)?.toDouble() ?? 0,
    milestones: (j['milestones'] as List<dynamic>? ?? [])
        .map((e) => GoalMilestone.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    notes: j['notes'] as String? ?? '',
  );
}

class AiMessage {
  const AiMessage({
    required this.id,
    required this.role, // user | assistant | system_notice
    required this.content,
    required this.createdAt,
    this.isError = false,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;
  final bool isError;

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'content': content,
    'createdAt': createdAt.toIso8601String(),
    'isError': isError,
  };

  factory AiMessage.fromJson(Map<String, dynamic> j) => AiMessage(
    id: j['id'] as String,
    role: j['role'] as String? ?? 'user',
    content: j['content'] as String? ?? '',
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    isError: j['isError'] as bool? ?? false,
  );
}

class AiConversation {
  const AiConversation({
    required this.id,
    required this.title,
    this.messages = const [],
    required this.updatedAt,
  });

  final String id;
  final String title;
  final List<AiMessage> messages;
  final DateTime updatedAt;

  AiConversation copyWith({
    String? title,
    List<AiMessage>? messages,
    DateTime? updatedAt,
  }) => AiConversation(
    id: id,
    title: title ?? this.title,
    messages: messages ?? this.messages,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'messages': messages.map((m) => m.toJson()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory AiConversation.fromJson(Map<String, dynamic> j) => AiConversation(
    id: j['id'] as String,
    title: j['title'] as String? ?? 'New Conversation',
    messages: (j['messages'] as List<dynamic>? ?? [])
        .map((e) => AiMessage.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class LifeScoreWeights {
  const LifeScoreWeights({
    this.goals = 25,
    this.habits = 20,
    this.tasks = 15,
    this.learning = 15,
    this.timeManagement = 10,
    this.finance = 10,
    this.fitness = 5,
  });

  final double goals;
  final double habits;
  final double tasks;
  final double learning;
  final double timeManagement;
  final double finance;
  final double fitness;

  double get total =>
      goals + habits + tasks + learning + timeManagement + finance + fitness;

  LifeScoreWeights copyWith({
    double? goals,
    double? habits,
    double? tasks,
    double? learning,
    double? timeManagement,
    double? finance,
    double? fitness,
  }) => LifeScoreWeights(
    goals: goals ?? this.goals,
    habits: habits ?? this.habits,
    tasks: tasks ?? this.tasks,
    learning: learning ?? this.learning,
    timeManagement: timeManagement ?? this.timeManagement,
    finance: finance ?? this.finance,
    fitness: fitness ?? this.fitness,
  );

  Map<String, dynamic> toJson() => {
    'goals': goals,
    'habits': habits,
    'tasks': tasks,
    'learning': learning,
    'timeManagement': timeManagement,
    'finance': finance,
    'fitness': fitness,
  };

  factory LifeScoreWeights.fromJson(Map<String, dynamic> j) => LifeScoreWeights(
    goals: (j['goals'] as num?)?.toDouble() ?? 25,
    habits: (j['habits'] as num?)?.toDouble() ?? 20,
    tasks: (j['tasks'] as num?)?.toDouble() ?? 15,
    learning: (j['learning'] as num?)?.toDouble() ?? 15,
    timeManagement: (j['timeManagement'] as num?)?.toDouble() ?? 10,
    finance: (j['finance'] as num?)?.toDouble() ?? 10,
    fitness: (j['fitness'] as num?)?.toDouble() ?? 5,
  );
}

class NotificationPrefs {
  const NotificationPrefs({
    this.enabled = true,
    this.dailyGoals = true,
    this.habits = true,
    this.tasks = true,
    this.studySessions = true,
    this.financialReviews = false,
    this.weeklyReviews = true,
    this.monthlyReviews = true,
    this.deadlines = true,
  });

  final bool enabled;
  final bool dailyGoals;
  final bool habits;
  final bool tasks;
  final bool studySessions;
  final bool financialReviews;
  final bool weeklyReviews;
  final bool monthlyReviews;
  final bool deadlines;

  NotificationPrefs copyWith({
    bool? enabled,
    bool? dailyGoals,
    bool? habits,
    bool? tasks,
    bool? studySessions,
    bool? financialReviews,
    bool? weeklyReviews,
    bool? monthlyReviews,
    bool? deadlines,
  }) => NotificationPrefs(
    enabled: enabled ?? this.enabled,
    dailyGoals: dailyGoals ?? this.dailyGoals,
    habits: habits ?? this.habits,
    tasks: tasks ?? this.tasks,
    studySessions: studySessions ?? this.studySessions,
    financialReviews: financialReviews ?? this.financialReviews,
    weeklyReviews: weeklyReviews ?? this.weeklyReviews,
    monthlyReviews: monthlyReviews ?? this.monthlyReviews,
    deadlines: deadlines ?? this.deadlines,
  );

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'dailyGoals': dailyGoals,
    'habits': habits,
    'tasks': tasks,
    'studySessions': studySessions,
    'financialReviews': financialReviews,
    'weeklyReviews': weeklyReviews,
    'monthlyReviews': monthlyReviews,
    'deadlines': deadlines,
  };

  factory NotificationPrefs.fromJson(Map<String, dynamic> j) =>
      NotificationPrefs(
        enabled: j['enabled'] as bool? ?? true,
        dailyGoals: j['dailyGoals'] as bool? ?? true,
        habits: j['habits'] as bool? ?? true,
        tasks: j['tasks'] as bool? ?? true,
        studySessions: j['studySessions'] as bool? ?? true,
        financialReviews: j['financialReviews'] as bool? ?? false,
        weeklyReviews: j['weeklyReviews'] as bool? ?? true,
        monthlyReviews: j['monthlyReviews'] as bool? ?? true,
        deadlines: j['deadlines'] as bool? ?? true,
      );
}

class AiPrivacyPrefs {
  const AiPrivacyPrefs({
    this.memoryEnabled = true,
    this.shareGoals = true,
    this.shareHabits = true,
    this.shareTasks = true,
    this.shareLearning = true,
    this.shareFinance = false,
    this.shareFitness = true,
    this.shareProjects = true,
  });

  final bool memoryEnabled;
  final bool shareGoals;
  final bool shareHabits;
  final bool shareTasks;
  final bool shareLearning;
  final bool shareFinance;
  final bool shareFitness;
  final bool shareProjects;

  AiPrivacyPrefs copyWith({
    bool? memoryEnabled,
    bool? shareGoals,
    bool? shareHabits,
    bool? shareTasks,
    bool? shareLearning,
    bool? shareFinance,
    bool? shareFitness,
    bool? shareProjects,
  }) => AiPrivacyPrefs(
    memoryEnabled: memoryEnabled ?? this.memoryEnabled,
    shareGoals: shareGoals ?? this.shareGoals,
    shareHabits: shareHabits ?? this.shareHabits,
    shareTasks: shareTasks ?? this.shareTasks,
    shareLearning: shareLearning ?? this.shareLearning,
    shareFinance: shareFinance ?? this.shareFinance,
    shareFitness: shareFitness ?? this.shareFitness,
    shareProjects: shareProjects ?? this.shareProjects,
  );

  Map<String, dynamic> toJson() => {
    'memoryEnabled': memoryEnabled,
    'shareGoals': shareGoals,
    'shareHabits': shareHabits,
    'shareTasks': shareTasks,
    'shareLearning': shareLearning,
    'shareFinance': shareFinance,
    'shareFitness': shareFitness,
    'shareProjects': shareProjects,
  };

  factory AiPrivacyPrefs.fromJson(Map<String, dynamic> j) => AiPrivacyPrefs(
    memoryEnabled: j['memoryEnabled'] as bool? ?? true,
    shareGoals: j['shareGoals'] as bool? ?? true,
    shareHabits: j['shareHabits'] as bool? ?? true,
    shareTasks: j['shareTasks'] as bool? ?? true,
    shareLearning: j['shareLearning'] as bool? ?? true,
    shareFinance: j['shareFinance'] as bool? ?? false,
    shareFitness: j['shareFitness'] as bool? ?? true,
    shareProjects: j['shareProjects'] as bool? ?? true,
  );
}

class YearlyVision {
  const YearlyVision({
    this.year = 2027,
    this.visionStatement = '',
    this.careerTarget = '',
    this.financialTarget = '',
    this.personalTarget = '',
    this.quarterlyMilestones = const ['', '', '', ''],
  });

  final int year;
  final String visionStatement;
  final String careerTarget;
  final String financialTarget;
  final String personalTarget;
  final List<String> quarterlyMilestones;

  Map<String, dynamic> toJson() => {
    'year': year,
    'visionStatement': visionStatement,
    'careerTarget': careerTarget,
    'financialTarget': financialTarget,
    'personalTarget': personalTarget,
    'quarterlyMilestones': quarterlyMilestones,
  };

  factory YearlyVision.fromJson(Map<String, dynamic> j) => YearlyVision(
    year: (j['year'] as num?)?.toInt() ?? DateTime.now().year,
    visionStatement: j['visionStatement'] as String? ?? '',
    careerTarget: j['careerTarget'] as String? ?? '',
    financialTarget: j['financialTarget'] as String? ?? '',
    personalTarget: j['personalTarget'] as String? ?? '',
    quarterlyMilestones: (j['quarterlyMilestones'] as List<dynamic>? ?? ['', '', '', ''])
        .map((e) => '$e')
        .toList(),
  );
}

class LifeOsData {
  const LifeOsData({
    this.goals = const [],
    this.habits = const [],
    this.habitLogs = const [],
    this.tasks = const [],
    this.focusSessions = const [],
    this.transactions = const [],
    this.debts = const [],
    this.subscriptions = const [],
    this.financeSettings = const FinanceSettings(),
    this.courses = const [],
    this.mockTests = const [],
    this.jobApplications = const [],
    this.fitnessEntries = const [],
    this.notes = const [],
    this.projects = const [],
    this.conversations = const [],
    this.scoreWeights = const LifeScoreWeights(),
    this.notificationPrefs = const NotificationPrefs(),
    this.aiPrivacyPrefs = const AiPrivacyPrefs(),
    this.yearlyVision = const YearlyVision(),
    this.themeId = AppThemeId.midnightBlack,
    this.brightnessPreference = AppBrightnessPreference.dark,
    this.dashboardSectionOrder = const [
      'life_score',
      'quick_actions',
      'today_habits',
      'today_tasks',
      'core_modules',
      'weekly_overview',
    ],
  });

  final List<Goal> goals;
  final List<Habit> habits;
  final List<HabitLog> habitLogs;
  final List<TaskItem> tasks;
  final List<FocusSession> focusSessions;
  final List<FinancialTransaction> transactions;
  final List<DebtRecord> debts;
  final List<SubscriptionRecord> subscriptions;
  final FinanceSettings financeSettings;
  final List<LearningCourse> courses;
  final List<MockTestScore> mockTests;
  final List<JobApplication> jobApplications;
  final List<FitnessEntry> fitnessEntries;
  final List<JournalNote> notes;
  final List<ProjectItem> projects;
  final List<AiConversation> conversations;
  final LifeScoreWeights scoreWeights;
  final NotificationPrefs notificationPrefs;
  final AiPrivacyPrefs aiPrivacyPrefs;
  final YearlyVision yearlyVision;
  final AppThemeId themeId;
  final AppBrightnessPreference brightnessPreference;
  final List<String> dashboardSectionOrder;

  LifeOsData copyWith({
    List<Goal>? goals,
    List<Habit>? habits,
    List<HabitLog>? habitLogs,
    List<TaskItem>? tasks,
    List<FocusSession>? focusSessions,
    List<FinancialTransaction>? transactions,
    List<DebtRecord>? debts,
    List<SubscriptionRecord>? subscriptions,
    FinanceSettings? financeSettings,
    List<LearningCourse>? courses,
    List<MockTestScore>? mockTests,
    List<JobApplication>? jobApplications,
    List<FitnessEntry>? fitnessEntries,
    List<JournalNote>? notes,
    List<ProjectItem>? projects,
    List<AiConversation>? conversations,
    LifeScoreWeights? scoreWeights,
    NotificationPrefs? notificationPrefs,
    AiPrivacyPrefs? aiPrivacyPrefs,
    YearlyVision? yearlyVision,
    AppThemeId? themeId,
    AppBrightnessPreference? brightnessPreference,
    List<String>? dashboardSectionOrder,
  }) => LifeOsData(
    goals: goals ?? this.goals,
    habits: habits ?? this.habits,
    habitLogs: habitLogs ?? this.habitLogs,
    tasks: tasks ?? this.tasks,
    focusSessions: focusSessions ?? this.focusSessions,
    transactions: transactions ?? this.transactions,
    debts: debts ?? this.debts,
    subscriptions: subscriptions ?? this.subscriptions,
    financeSettings: financeSettings ?? this.financeSettings,
    courses: courses ?? this.courses,
    mockTests: mockTests ?? this.mockTests,
    jobApplications: jobApplications ?? this.jobApplications,
    fitnessEntries: fitnessEntries ?? this.fitnessEntries,
    notes: notes ?? this.notes,
    projects: projects ?? this.projects,
    conversations: conversations ?? this.conversations,
    scoreWeights: scoreWeights ?? this.scoreWeights,
    notificationPrefs: notificationPrefs ?? this.notificationPrefs,
    aiPrivacyPrefs: aiPrivacyPrefs ?? this.aiPrivacyPrefs,
    yearlyVision: yearlyVision ?? this.yearlyVision,
    themeId: themeId ?? this.themeId,
    brightnessPreference: brightnessPreference ?? this.brightnessPreference,
    dashboardSectionOrder: dashboardSectionOrder ?? this.dashboardSectionOrder,
  );

  Map<String, dynamic> toJson() => {
    'goals': goals.map((e) => e.toJson()).toList(),
    'habits': habits.map((e) => e.toJson()).toList(),
    'habitLogs': habitLogs.map((e) => e.toJson()).toList(),
    'tasks': tasks.map((e) => e.toJson()).toList(),
    'focusSessions': focusSessions.map((e) => e.toJson()).toList(),
    'transactions': transactions.map((e) => e.toJson()).toList(),
    'debts': debts.map((e) => e.toJson()).toList(),
    'subscriptions': subscriptions.map((e) => e.toJson()).toList(),
    'financeSettings': financeSettings.toJson(),
    'courses': courses.map((e) => e.toJson()).toList(),
    'mockTests': mockTests.map((e) => e.toJson()).toList(),
    'jobApplications': jobApplications.map((e) => e.toJson()).toList(),
    'fitnessEntries': fitnessEntries.map((e) => e.toJson()).toList(),
    'notes': notes.map((e) => e.toJson()).toList(),
    'projects': projects.map((e) => e.toJson()).toList(),
    'conversations': conversations.map((e) => e.toJson()).toList(),
    'scoreWeights': scoreWeights.toJson(),
    'notificationPrefs': notificationPrefs.toJson(),
    'aiPrivacyPrefs': aiPrivacyPrefs.toJson(),
    'yearlyVision': yearlyVision.toJson(),
    'themeId': themeId.id,
    'brightnessPreference': brightnessPreference.id,
    'dashboardSectionOrder': dashboardSectionOrder,
  };

  factory LifeOsData.fromJson(Map<String, dynamic> j) => LifeOsData(
    goals: (j['goals'] as List<dynamic>? ?? [])
        .map((e) => Goal.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    habits: (j['habits'] as List<dynamic>? ?? [])
        .map((e) => Habit.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    habitLogs: (j['habitLogs'] as List<dynamic>? ?? [])
        .map((e) => HabitLog.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    tasks: (j['tasks'] as List<dynamic>? ?? [])
        .map((e) => TaskItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    focusSessions: (j['focusSessions'] as List<dynamic>? ?? [])
        .map((e) => FocusSession.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    transactions: (j['transactions'] as List<dynamic>? ?? [])
        .map((e) => FinancialTransaction.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    debts: (j['debts'] as List<dynamic>? ?? [])
        .map((e) => DebtRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    subscriptions: (j['subscriptions'] as List<dynamic>? ?? [])
        .map((e) => SubscriptionRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    financeSettings: j['financeSettings'] is Map
        ? FinanceSettings.fromJson(Map<String, dynamic>.from(j['financeSettings'] as Map))
        : const FinanceSettings(),
    courses: (j['courses'] as List<dynamic>? ?? [])
        .map((e) => LearningCourse.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    mockTests: (j['mockTests'] as List<dynamic>? ?? [])
        .map((e) => MockTestScore.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    jobApplications: (j['jobApplications'] as List<dynamic>? ?? [])
        .map((e) => JobApplication.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    fitnessEntries: (j['fitnessEntries'] as List<dynamic>? ?? [])
        .map((e) => FitnessEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    notes: (j['notes'] as List<dynamic>? ?? [])
        .map((e) => JournalNote.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    projects: (j['projects'] as List<dynamic>? ?? [])
        .map((e) => ProjectItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    conversations: (j['conversations'] as List<dynamic>? ?? [])
        .map((e) => AiConversation.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    scoreWeights: j['scoreWeights'] is Map
        ? LifeScoreWeights.fromJson(Map<String, dynamic>.from(j['scoreWeights'] as Map))
        : const LifeScoreWeights(),
    notificationPrefs: j['notificationPrefs'] is Map
        ? NotificationPrefs.fromJson(Map<String, dynamic>.from(j['notificationPrefs'] as Map))
        : const NotificationPrefs(),
    aiPrivacyPrefs: j['aiPrivacyPrefs'] is Map
        ? AiPrivacyPrefs.fromJson(Map<String, dynamic>.from(j['aiPrivacyPrefs'] as Map))
        : const AiPrivacyPrefs(),
    yearlyVision: j['yearlyVision'] is Map
        ? YearlyVision.fromJson(Map<String, dynamic>.from(j['yearlyVision'] as Map))
        : const YearlyVision(),
    themeId: AppThemeId.fromId(j['themeId'] as String?),
    brightnessPreference:
        AppBrightnessPreference.fromId(j['brightnessPreference'] as String?),
    dashboardSectionOrder: (j['dashboardSectionOrder'] as List<dynamic>? ??
            const [
              'life_score',
              'quick_actions',
              'today_habits',
              'today_tasks',
              'core_modules',
              'weekly_overview',
            ])
        .map((e) => '$e')
        .toList(),
  );
}
