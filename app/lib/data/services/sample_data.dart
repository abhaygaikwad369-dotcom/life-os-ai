import 'package:uuid/uuid.dart';

import '../../domain/models/entities.dart';
import '../../domain/models/enums_and_themes.dart';

/// Optional, user-triggered sample dataset aligned with the reference mockups.
/// Never auto-loaded for real users without their explicit action.
LifeOsData buildSampleWorkspace() {
  const uuid = Uuid();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  final hWater = Habit(
    id: uuid.v4(),
    title: 'Drink Water',
    category: 'Health',
    targetText: '3 Litres · Daily',
    reminderTime: '09:00',
    iconKey: 'water',
    createdAt: today.subtract(const Duration(days: 30)),
  );
  final hExercise = Habit(
    id: uuid.v4(),
    title: 'Exercise',
    category: 'Fitness',
    targetText: '45 min · Daily',
    reminderTime: '06:30',
    iconKey: 'fitness',
    createdAt: today.subtract(const Duration(days: 30)),
  );
  final hRead = Habit(
    id: uuid.v4(),
    title: 'Read Books',
    category: 'Learning',
    targetText: '20 Pages · Daily',
    reminderTime: '21:00',
    iconKey: 'book',
    createdAt: today.subtract(const Duration(days: 30)),
  );
  final hStudy = Habit(
    id: uuid.v4(),
    title: 'Study Civil Engineering',
    category: 'Education',
    targetText: '3 Hours · Daily',
    reminderTime: '18:00',
    iconKey: 'school',
    createdAt: today.subtract(const Duration(days: 30)),
  );
  final hSleep = Habit(
    id: uuid.v4(),
    title: 'Sleep Early',
    category: 'Health',
    targetText: 'Before 11 PM · Daily',
    reminderTime: '22:30',
    iconKey: 'moon',
    createdAt: today.subtract(const Duration(days: 30)),
  );
  final hScreen = Habit(
    id: uuid.v4(),
    title: 'Reduce Screen Time',
    category: 'Productivity',
    polarity: HabitPolarity.negative,
    targetText: 'Under 2 hrs leisure',
    iconKey: 'phone',
    createdAt: today.subtract(const Duration(days: 30)),
  );

  final habits = [hWater, hExercise, hRead, hStudy, hSleep, hScreen];
  final habitLogs = <HabitLog>[];
  for (var i = 0; i < 21; i++) {
    final d = today.subtract(Duration(days: i));
    final key = dateKey(d);
    if (i == 0) {
      habitLogs.add(HabitLog(habitId: hWater.id, date: key));
      habitLogs.add(HabitLog(habitId: hExercise.id, date: key));
      habitLogs.add(HabitLog(habitId: hRead.id, date: key));
    } else {
      habitLogs.add(HabitLog(habitId: hWater.id, date: key));
      if (i % 5 != 0) habitLogs.add(HabitLog(habitId: hExercise.id, date: key));
      if (i % 4 != 0) habitLogs.add(HabitLog(habitId: hRead.id, date: key));
      if (i % 3 != 0) habitLogs.add(HabitLog(habitId: hStudy.id, date: key));
      if (i % 6 != 0) habitLogs.add(HabitLog(habitId: hSleep.id, date: key));
      if (i % 2 == 0) habitLogs.add(HabitLog(habitId: hScreen.id, date: key));
    }
  }

  final gCivil = Goal(
    id: uuid.v4(),
    title: 'Complete Civil Engineering Syllabus',
    description: 'Master all 6 core subjects with mock tests and revision notes.',
    category: GoalCategory.education,
    horizon: GoalHorizon.yearly,
    startDate: today.subtract(const Duration(days: 40)),
    deadline: today.add(const Duration(days: 150)),
    priority: PriorityLevel.high,
    targetValue: 100,
    currentValue: 35,
    unit: '%',
    milestones: [
      GoalMilestone(id: uuid.v4(), title: 'Finish Structural Engineering basics', completed: true),
      GoalMilestone(id: uuid.v4(), title: 'Complete Surveying field notes', completed: true),
      GoalMilestone(id: uuid.v4(), title: 'Solve 5 Transportation mock papers'),
    ],
  );
  final gWeight = Goal(
    id: uuid.v4(),
    title: 'Lose 5 Kg Weight',
    description: 'Consistent exercise, hydration, and sleep schedule.',
    category: GoalCategory.fitness,
    horizon: GoalHorizon.quarterly,
    startDate: today.subtract(const Duration(days: 50)),
    deadline: today.add(const Duration(days: 70)),
    priority: PriorityLevel.medium,
    targetValue: 5,
    currentValue: 4,
    unit: 'kg',
  );
  final gSave = Goal(
    id: uuid.v4(),
    title: 'Save ₹50,000',
    description: 'Build emergency reserve and disciplined savings rate.',
    category: GoalCategory.finance,
    horizon: GoalHorizon.yearly,
    startDate: today.subtract(const Duration(days: 30)),
    deadline: today.add(const Duration(days: 180)),
    priority: PriorityLevel.medium,
    targetValue: 50000,
    currentValue: 35000,
    unit: '₹',
  );
  final gPython = Goal(
    id: uuid.v4(),
    title: 'Learn Python Programming',
    description: 'Complete 100 lessons and automate engineering calculations.',
    category: GoalCategory.skills,
    horizon: GoalHorizon.quarterly,
    startDate: today.subtract(const Duration(days: 14)),
    deadline: today.add(const Duration(days: 90)),
    priority: PriorityLevel.low,
    targetValue: 100,
    currentValue: 20,
    unit: 'lessons',
  );

  final tasks = [
    TaskItem(
      id: uuid.v4(),
      title: 'Revise Structural Analysis Shear Force diagrams',
      dueDate: today,
      startHour: 9,
      estimatedMinutes: 60,
      priority: PriorityLevel.high,
      isTopPriority: true,
      goalId: gCivil.id,
      subtasks: [
        SubTask(id: uuid.v4(), title: 'Review formulas', done: true),
        SubTask(id: uuid.v4(), title: 'Solve 5 beam examples'),
      ],
    ),
    TaskItem(
      id: uuid.v4(),
      title: 'Complete Python functions practice set',
      dueDate: today,
      startHour: 14,
      estimatedMinutes: 45,
      priority: PriorityLevel.medium,
      isTopPriority: true,
      goalId: gPython.id,
    ),
    TaskItem(
      id: uuid.v4(),
      title: 'Update monthly budget & review subscriptions',
      dueDate: today,
      startHour: 19,
      estimatedMinutes: 25,
      priority: PriorityLevel.medium,
      completed: true,
      completedAt: now,
    ),
    TaskItem(
      id: uuid.v4(),
      title: 'Evening 45 min strength workout',
      dueDate: today,
      startHour: 17,
      estimatedMinutes: 45,
      priority: PriorityLevel.high,
      isTopPriority: true,
      goalId: gWeight.id,
    ),
    TaskItem(
      id: uuid.v4(),
      title: 'Prepare Environmental Engineering notes',
      dueDate: today.add(const Duration(days: 2)),
      estimatedMinutes: 90,
      priority: PriorityLevel.low,
      goalId: gCivil.id,
    ),
  ];

  final focusSessions = [
    FocusSession(
      id: uuid.v4(),
      label: 'Structural Engineering Deep Work',
      minutes: 90,
      recordedAt: today.subtract(const Duration(days: 1)),
    ),
    FocusSession(
      id: uuid.v4(),
      label: 'Python Lessons',
      minutes: 60,
      recordedAt: today,
    ),
    FocusSession(
      id: uuid.v4(),
      label: 'Social Media Scroll',
      minutes: 35,
      recordedAt: today,
      isDistraction: true,
    ),
    FocusSession(
      id: uuid.v4(),
      label: 'Mock Test Review',
      minutes: 75,
      recordedAt: today.subtract(const Duration(days: 2)),
    ),
  ];

  final transactions = [
    FinancialTransaction(
      id: uuid.v4(),
      title: 'Freelance / Stipend Income',
      amount: 45000,
      type: TransactionType.income,
      category: 'Income',
      date: today.subtract(const Duration(days: 2)),
    ),
    FinancialTransaction(
      id: uuid.v4(),
      title: 'Rent & Utilities',
      amount: 8000,
      type: TransactionType.expense,
      category: 'Housing',
      date: today.subtract(const Duration(days: 1)),
    ),
    FinancialTransaction(
      id: uuid.v4(),
      title: 'Groceries & Meals',
      amount: 3200,
      type: TransactionType.expense,
      category: 'Food',
      date: today,
    ),
    FinancialTransaction(
      id: uuid.v4(),
      title: 'Books & Online Course',
      amount: 1300,
      type: TransactionType.expense,
      category: 'Education',
      date: today,
    ),
    FinancialTransaction(
      id: uuid.v4(),
      title: 'Monthly Reserve Deposit',
      amount: 15000,
      type: TransactionType.savings,
      category: 'Emergency Fund',
      date: today,
    ),
  ];

  final courses = [
    LearningCourse(
      id: uuid.v4(),
      title: 'Structural Engineering',
      category: 'Civil Engineering',
      studyHours: 14.5,
      examDate: today.add(const Duration(days: 75)),
      syllabusTopics: [
        SubTask(id: uuid.v4(), title: 'Bending Moment & Shear Force', done: true),
        SubTask(id: uuid.v4(), title: 'RCC Beam Design', done: true),
        SubTask(id: uuid.v4(), title: 'Steel Structures Connections'),
        SubTask(id: uuid.v4(), title: 'Matrix Method of Analysis'),
      ],
    ),
    LearningCourse(
      id: uuid.v4(),
      title: 'Environmental Engineering',
      category: 'Civil Engineering',
      studyHours: 6.0,
      syllabusTopics: [
        SubTask(id: uuid.v4(), title: 'Water Demand & Quality', done: true),
        SubTask(id: uuid.v4(), title: 'Sedimentation & Filtration'),
        SubTask(id: uuid.v4(), title: 'Sewage Treatment Processes'),
      ],
    ),
    LearningCourse(
      id: uuid.v4(),
      title: 'Transportation Engineering',
      category: 'Civil Engineering',
      studyHours: 4.5,
      totalLessons: 12,
      completedLessons: 3,
    ),
    LearningCourse(
      id: uuid.v4(),
      title: 'Geotechnical Engineering',
      category: 'Civil Engineering',
      studyHours: 5.0,
      totalLessons: 10,
      completedLessons: 4,
    ),
    LearningCourse(
      id: uuid.v4(),
      title: 'Surveying',
      category: 'Civil Engineering',
      studyHours: 8.0,
      totalLessons: 8,
      completedLessons: 6,
    ),
    LearningCourse(
      id: uuid.v4(),
      title: 'Construction Management',
      category: 'Civil Engineering',
      studyHours: 3.0,
      totalLessons: 10,
      completedLessons: 2,
    ),
  ];

  final fitnessEntries = List.generate(7, (i) {
    final d = today.subtract(Duration(days: i));
    return FitnessEntry(
      id: uuid.v4(),
      date: dateKey(d),
      workoutType: i == 3 ? 'Rest' : 'Strength & Cardio',
      workoutMinutes: i == 3 ? 0 : 45,
      waterLiters: 2.5 + (i % 2) * 0.5,
      sleepHours: 7.0 + (i % 3) * 0.4,
      steps: 7200 + i * 350,
      weightKg: 72.5 - (6 - i) * 0.1,
      isRestDay: i == 3,
    );
  });

  final notes = [
    JournalNote(
      id: uuid.v4(),
      title: "Today's Reflection",
      content: 'Stayed focused during the morning structural analysis block. Tomorrow keep distractions below 30 min.',
      type: NoteType.dailyJournal,
      category: 'Reflection',
      tags: ['focus', 'study'],
      isFavorite: true,
      createdAt: now.subtract(const Duration(hours: 4)),
      updatedAt: now.subtract(const Duration(hours: 4)),
    ),
    JournalNote(
      id: uuid.v4(),
      title: "Tomorrow's Plan",
      content: '1. Complete RCC beam notes\n2. 45 min workout\n3. Python functions practice',
      type: NoteType.plan,
      category: 'Planning',
      tags: ['plan'],
      createdAt: now.subtract(const Duration(days: 1)),
      updatedAt: now.subtract(const Duration(days: 1)),
    ),
    JournalNote(
      id: uuid.v4(),
      title: 'Sample Milestone Achieved',
      content: 'Completed the first 3 weeks of consistent hydration and morning exercise.',
      type: NoteType.quickNote,
      category: 'Achievement',
      tags: ['streak'],
      createdAt: now.subtract(const Duration(days: 2)),
      updatedAt: now.subtract(const Duration(days: 2)),
    ),
  ];

  final projects = [
    ProjectItem(
      id: uuid.v4(),
      name: 'LIFE OS AI Release v1.0',
      description: 'Complete architecture, Android APK, and responsive web rollout.',
      startDate: today.subtract(const Duration(days: 14)),
      endDate: today.add(const Duration(days: 30)),
      status: ProjectStatus.active,
      priority: PriorityLevel.high,
      budget: 5000,
      milestones: [
        GoalMilestone(id: uuid.v4(), title: 'Design System & 10 Themes', completed: true),
        GoalMilestone(id: uuid.v4(), title: 'Core Modules & Persistence', completed: true),
        GoalMilestone(id: uuid.v4(), title: 'Configure Gemini Backend Key'),
      ],
    ),
    ProjectItem(
      id: uuid.v4(),
      name: 'Bridge Design Mini-Project',
      description: 'Structural load analysis and CAD documentation.',
      startDate: today.subtract(const Duration(days: 7)),
      endDate: today.add(const Duration(days: 45)),
      status: ProjectStatus.planning,
      priority: PriorityLevel.medium,
      budget: 2500,
    ),
  ];

  return LifeOsData(
    goals: [gCivil, gWeight, gSave, gPython],
    habits: habits,
    habitLogs: habitLogs,
    tasks: tasks,
    focusSessions: focusSessions,
    transactions: transactions,
    debts: [
      DebtRecord(
        id: uuid.v4(),
        name: 'Education Equipment Loan',
        totalAmount: 25000,
        remainingAmount: 10000,
        dueDate: today.add(const Duration(days: 120)),
      ),
    ],
    subscriptions: [
      SubscriptionRecord(
        id: uuid.v4(),
        name: 'Cloud Backup & Storage',
        monthlyCost: 130,
        renewalDay: 15,
      ),
      SubscriptionRecord(
        id: uuid.v4(),
        name: 'Learning Platform Plan',
        monthlyCost: 499,
        renewalDay: 5,
      ),
    ],
    financeSettings: const FinanceSettings(
      monthlyBudget: 20000,
      savingsGoal: 100000,
      emergencyFundTarget: 60000,
      emergencyFundCurrent: 35000,
    ),
    courses: courses,
    mockTests: [
      MockTestScore(
        id: uuid.v4(),
        subject: 'Structural Engineering',
        score: 76,
        maxScore: 100,
        date: today.subtract(const Duration(days: 5)),
      ),
      MockTestScore(
        id: uuid.v4(),
        subject: 'Surveying',
        score: 84,
        maxScore: 100,
        date: today.subtract(const Duration(days: 2)),
      ),
    ],
    jobApplications: [
      JobApplication(
        id: uuid.v4(),
        company: 'InfraCore Engineering',
        role: 'Graduate Civil Engineer',
        status: 'Interview',
        appliedDate: today.subtract(const Duration(days: 10)),
        notes: 'Prepare RCC design fundamentals.',
      ),
    ],
    fitnessEntries: fitnessEntries,
    notes: notes,
    projects: projects,
    yearlyVision: YearlyVision(
      year: now.year,
      visionStatement: 'Build deep engineering competence, consistent health, and financial discipline.',
      careerTarget: 'Complete civil engineering syllabus & launch portfolio projects.',
      financialTarget: 'Build ₹60,000 emergency fund and save 30% monthly.',
      personalTarget: 'Maintain 85%+ habit consistency across the year.',
      quarterlyMilestones: [
        'Q1: Finish core Structural & Surveying modules',
        'Q2: Complete 2 practical projects & Python basics',
        'Q3: Mock tests > 80% & internship/job interviews',
        'Q4: Full annual review & next-year plan',
      ],
    ),
  );
}
