import 'package:material_ui/material_ui.dart';

enum AppThemeId {
  midnightBlack('midnight_black', 'Midnight Black', 'Deep black with neon purple'),
  pureWhite('pure_white', 'Pure White', 'Crisp minimal light canvas'),
  oceanBlue('ocean_blue', 'Ocean Blue', 'Deep navy with cyan highlights'),
  emeraldGreen('emerald_green', 'Emerald Green', 'Obsidian with vibrant emerald'),
  royalPurple('royal_purple', 'Royal Purple', 'Rich violet luxury surfaces'),
  sunsetOrange('sunset_orange', 'Sunset Orange', 'Warm charcoal with amber glow'),
  graphiteGrey('graphite_grey', 'Graphite Grey', 'Neutral slate pro studio'),
  arcticSilver('arctic_silver', 'Arctic Silver', 'Cool frosty silver minimalism'),
  forestDark('forest_dark', 'Forest Dark', 'Deep pine with sage accents'),
  premiumGold('premium_gold', 'Premium Gold', 'Noir canvas with champagne gold');

  const AppThemeId(this.id, this.label, this.description);
  final String id;
  final String label;
  final String description;

  static AppThemeId fromId(String? value) {
    return AppThemeId.values.firstWhere(
      (t) => t.id == value,
      orElse: () => AppThemeId.midnightBlack,
    );
  }
}

enum AppBrightnessPreference {
  dark('dark', 'Dark'),
  light('light', 'Light'),
  system('system', 'System');

  const AppBrightnessPreference(this.id, this.label);
  final String id;
  final String label;

  static AppBrightnessPreference fromId(String? value) {
    return AppBrightnessPreference.values.firstWhere(
      (m) => m.id == value,
      orElse: () => AppBrightnessPreference.dark,
    );
  }

  ThemeMode get themeMode => switch (this) {
    AppBrightnessPreference.dark => ThemeMode.dark,
    AppBrightnessPreference.light => ThemeMode.light,
    AppBrightnessPreference.system => ThemeMode.system,
  };
}

enum PriorityLevel {
  high('high', 'High'),
  medium('medium', 'Medium'),
  low('low', 'Low');

  const PriorityLevel(this.id, this.label);
  final String id;
  final String label;

  static PriorityLevel fromId(String? value) => PriorityLevel.values.firstWhere(
    (e) => e.id == value,
    orElse: () => PriorityLevel.medium,
  );
}

enum GoalCategory {
  personalDevelopment('personal_development', 'Personal Dev.'),
  education('education', 'Education'),
  career('career', 'Career'),
  business('business', 'Business'),
  finance('finance', 'Finance'),
  health('health', 'Health'),
  fitness('fitness', 'Fitness'),
  relationships('relationships', 'Relationships'),
  skills('skills', 'Skills'),
  travel('travel', 'Travel'),
  other('other', 'Other');

  const GoalCategory(this.id, this.label);
  final String id;
  final String label;

  static GoalCategory fromId(String? value) => GoalCategory.values.firstWhere(
    (e) => e.id == value,
    orElse: () => GoalCategory.personalDevelopment,
  );
}

enum GoalHorizon {
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly'),
  quarterly('quarterly', 'Quarterly'),
  yearly('yearly', 'Yearly'),
  longTerm('long_term', 'Long-Term');

  const GoalHorizon(this.id, this.label);
  final String id;
  final String label;

  static GoalHorizon fromId(String? value) => GoalHorizon.values.firstWhere(
    (e) => e.id == value,
    orElse: () => GoalHorizon.quarterly,
  );
}

enum GoalStatus {
  active('active', 'Active'),
  completed('completed', 'Completed'),
  paused('paused', 'Paused'),
  archived('archived', 'Archived');

  const GoalStatus(this.id, this.label);
  final String id;
  final String label;

  static GoalStatus fromId(String? value) => GoalStatus.values.firstWhere(
    (e) => e.id == value,
    orElse: () => GoalStatus.active,
  );
}

enum HabitFrequency {
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly'),
  custom('custom', 'Custom Days');

  const HabitFrequency(this.id, this.label);
  final String id;
  final String label;

  static HabitFrequency fromId(String? value) => HabitFrequency.values.firstWhere(
    (e) => e.id == value,
    orElse: () => HabitFrequency.daily,
  );
}

enum HabitPolarity {
  positive('positive', 'Build'),
  negative('negative', 'Avoid');

  const HabitPolarity(this.id, this.label);
  final String id;
  final String label;

  static HabitPolarity fromId(String? value) => HabitPolarity.values.firstWhere(
    (e) => e.id == value,
    orElse: () => HabitPolarity.positive,
  );
}

enum HabitStatus {
  active('active', 'Active'),
  paused('paused', 'Paused'),
  archived('archived', 'Archived');

  const HabitStatus(this.id, this.label);
  final String id;
  final String label;

  static HabitStatus fromId(String? value) => HabitStatus.values.firstWhere(
    (e) => e.id == value,
    orElse: () => HabitStatus.active,
  );
}

enum TransactionType {
  income('income', 'Income'),
  expense('expense', 'Expense'),
  savings('savings', 'Savings');

  const TransactionType(this.id, this.label);
  final String id;
  final String label;

  static TransactionType fromId(String? value) =>
      TransactionType.values.firstWhere(
        (e) => e.id == value,
        orElse: () => TransactionType.expense,
      );
}

enum NoteType {
  quickNote('quick_note', 'Notes'),
  dailyJournal('daily_journal', 'Reflections'),
  idea('idea', 'Ideas'),
  weeklyReview('weekly_review', 'Weekly Review'),
  monthlyReview('monthly_review', 'Monthly Review'),
  plan('plan', 'Plans');

  const NoteType(this.id, this.label);
  final String id;
  final String label;

  static NoteType fromId(String? value) => NoteType.values.firstWhere(
    (e) => e.id == value,
    orElse: () => NoteType.quickNote,
  );
}

enum ProjectStatus {
  planning('planning', 'Planning'),
  active('active', 'In Progress'),
  review('review', 'Review'),
  completed('completed', 'Completed'),
  paused('paused', 'Paused');

  const ProjectStatus(this.id, this.label);
  final String id;
  final String label;

  static ProjectStatus fromId(String? value) => ProjectStatus.values.firstWhere(
    (e) => e.id == value,
    orElse: () => ProjectStatus.planning,
  );
}

enum SubscriptionPlan {
  free('free', 'FREE', '₹0/mo'),
  pro('pro', 'PRO', '₹299/mo'),
  premium('premium', 'PREMIUM', '₹599/mo');

  const SubscriptionPlan(this.id, this.label, this.priceLabel);
  final String id;
  final String label;
  final String priceLabel;

  static SubscriptionPlan fromId(String? value) =>
      SubscriptionPlan.values.firstWhere(
        (e) => e.id == value,
        orElse: () => SubscriptionPlan.free,
      );
}

enum AuthMode {
  localDevice('local', 'Local Device'),
  cloudBackend('cloud', 'Cloud Backend');

  const AuthMode(this.id, this.label);
  final String id;
  final String label;
}

class LifeOsColors extends ThemeExtension<LifeOsColors> {
  const LifeOsColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.accent,
    required this.accentSecondary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color accent;
  final Color accentSecondary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  @override
  LifeOsColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? accent,
    Color? accentSecondary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
  }) {
    return LifeOsColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
    );
  }

  @override
  LifeOsColors lerp(ThemeExtension<LifeOsColors>? other, double t) {
    if (other is! LifeOsColors) return this;
    return LifeOsColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
    );
  }
}

class LifeOsThemes {
  static LifeOsColors paletteFor(AppThemeId id, {required bool isDark}) {
    switch (id) {
      case AppThemeId.midnightBlack:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF07070D),
                surface: Color(0xFF11121D),
                surfaceElevated: Color(0xFF1A1B2E),
                border: Color(0xFF2B2D4A),
                accent: Color(0xFF8B5CF6),
                accentSecondary: Color(0xFF38BDF8),
                success: Color(0xFF22E58B),
                warning: Color(0xFFF59E0B),
                danger: Color(0xFFEF4444),
                info: Color(0xFF60A5FA),
                textPrimary: Color(0xFFF8FAFC),
                textSecondary: Color(0xFFCBD5E1),
                textMuted: Color(0xFF94A3B8),
              )
            : _lightVariant(
                accent: const Color(0xFF7C3AED),
                secondary: const Color(0xFF2563EB),
                bg: const Color(0xFFF8F7FF),
              );
      case AppThemeId.pureWhite:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF0E0E10),
                surface: Color(0xFF18181B),
                surfaceElevated: Color(0xFF27272A),
                border: Color(0xFF3F3F46),
                accent: Color(0xFFA78BFA),
                accentSecondary: Color(0xFF22D3EE),
                success: Color(0xFF10B981),
                warning: Color(0xFFF59E0B),
                danger: Color(0xFFEF4444),
                info: Color(0xFF3B82F6),
                textPrimary: Color(0xFFFAFAFA),
                textSecondary: Color(0xFFD4D4D8),
                textMuted: Color(0xFFA1A1AA),
              )
            : _lightVariant(
                accent: const Color(0xFF6D28D9),
                secondary: const Color(0xFF0EA5E9),
                bg: const Color(0xFFFFFFFF),
              );
      case AppThemeId.oceanBlue:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF040D1A),
                surface: Color(0xFF0A192F),
                surfaceElevated: Color(0xFF112645),
                border: Color(0xFF1D3B66),
                accent: Color(0xFF38BDF8),
                accentSecondary: Color(0xFF6366F1),
                success: Color(0xFF2DD4BF),
                warning: Color(0xFFFBBF24),
                danger: Color(0xFFF87171),
                info: Color(0xFF60A5FA),
                textPrimary: Color(0xFFF0F9FF),
                textSecondary: Color(0xFFBAE6FD),
                textMuted: Color(0xFF7DD3FC),
              )
            : _lightVariant(
                accent: const Color(0xFF0284C7),
                secondary: const Color(0xFF4F46E5),
                bg: const Color(0xFFF0F9FF),
              );
      case AppThemeId.emeraldGreen:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF050E0B),
                surface: Color(0xFF0B1C16),
                surfaceElevated: Color(0xFF122B22),
                border: Color(0xFF1E4436),
                accent: Color(0xFF10B981),
                accentSecondary: Color(0xFF22D3EE),
                success: Color(0xFF34D399),
                warning: Color(0xFFFBBF24),
                danger: Color(0xFFF87171),
                info: Color(0xFF38BDF8),
                textPrimary: Color(0xFFECFDF5),
                textSecondary: Color(0xFFA7F3D0),
                textMuted: Color(0xFF6EE7B7),
              )
            : _lightVariant(
                accent: const Color(0xFF059669),
                secondary: const Color(0xFF0891B2),
                bg: const Color(0xFFECFDF5),
              );
      case AppThemeId.royalPurple:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF0C0617),
                surface: Color(0xFF170C2B),
                surfaceElevated: Color(0xFF241342),
                border: Color(0xFF3B206A),
                accent: Color(0xFFA855F7),
                accentSecondary: Color(0xFFEC4899),
                success: Color(0xFF22E58B),
                warning: Color(0xFFF59E0B),
                danger: Color(0xFFFB7185),
                info: Color(0xFF818CF8),
                textPrimary: Color(0xFFFAF5FF),
                textSecondary: Color(0xFFE9D5FF),
                textMuted: Color(0xFFC084FC),
              )
            : _lightVariant(
                accent: const Color(0xFF9333EA),
                secondary: const Color(0xFFDB2777),
                bg: const Color(0xFFFAF5FF),
              );
      case AppThemeId.sunsetOrange:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF120B08),
                surface: Color(0xFF1E130E),
                surfaceElevated: Color(0xFF2C1D15),
                border: Color(0xFF4B2E1E),
                accent: Color(0xFFF97316),
                accentSecondary: Color(0xFFF59E0B),
                success: Color(0xFF22C55E),
                warning: Color(0xFFFBBF24),
                danger: Color(0xFFEF4444),
                info: Color(0xFF38BDF8),
                textPrimary: Color(0xFFFFF7ED),
                textSecondary: Color(0xFFFED7AA),
                textMuted: Color(0xFFFDBA74),
              )
            : _lightVariant(
                accent: const Color(0xFFEA580C),
                secondary: const Color(0xFFD97706),
                bg: const Color(0xFFFFF7ED),
              );
      case AppThemeId.graphiteGrey:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF0F1115),
                surface: Color(0xFF181B22),
                surfaceElevated: Color(0xFF222732),
                border: Color(0xFF343B4B),
                accent: Color(0xFF818CF8),
                accentSecondary: Color(0xFF94A3B8),
                success: Color(0xFF34D399),
                warning: Color(0xFFFBBF24),
                danger: Color(0xFFF87171),
                info: Color(0xFF60A5FA),
                textPrimary: Color(0xFFF1F5F9),
                textSecondary: Color(0xFFCBD5E1),
                textMuted: Color(0xFF94A3B8),
              )
            : _lightVariant(
                accent: const Color(0xFF4F46E5),
                secondary: const Color(0xFF475569),
                bg: const Color(0xFFF1F5F9),
              );
      case AppThemeId.arcticSilver:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF0B1016),
                surface: Color(0xFF141C26),
                surfaceElevated: Color(0xFF1E2938),
                border: Color(0xFF304156),
                accent: Color(0xFF67E8F9),
                accentSecondary: Color(0xFFA5B4FC),
                success: Color(0xFF2DD4BF),
                warning: Color(0xFFFCD34D),
                danger: Color(0xFFFB7185),
                info: Color(0xFF93C5FD),
                textPrimary: Color(0xFFF8FAFC),
                textSecondary: Color(0xFFE2E8F0),
                textMuted: Color(0xFF94A3B8),
              )
            : _lightVariant(
                accent: const Color(0xFF0284C7),
                secondary: const Color(0xFF64748B),
                bg: const Color(0xFFF8FAFC),
              );
      case AppThemeId.forestDark:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF08100A),
                surface: Color(0xFF101D14),
                surfaceElevated: Color(0xFF182C1E),
                border: Color(0xFF274530),
                accent: Color(0xFF4ADE80),
                accentSecondary: Color(0xFFA3E635),
                success: Color(0xFF22C55E),
                warning: Color(0xFFEAB308),
                danger: Color(0xFFEF4444),
                info: Color(0xFF38BDF8),
                textPrimary: Color(0xFFF0FDF4),
                textSecondary: Color(0xFFBBF7D0),
                textMuted: Color(0xFF86EFAC),
              )
            : _lightVariant(
                accent: const Color(0xFF15803D),
                secondary: const Color(0xFF65A30D),
                bg: const Color(0xFFF0FDF4),
              );
      case AppThemeId.premiumGold:
        return isDark
            ? const LifeOsColors(
                background: Color(0xFF0B0A08),
                surface: Color(0xFF16130E),
                surfaceElevated: Color(0xFF221D15),
                border: Color(0xFF3D3323),
                accent: Color(0xFFEAB308),
                accentSecondary: Color(0xFFF59E0B),
                success: Color(0xFF22E58B),
                warning: Color(0xFFFBBF24),
                danger: Color(0xFFEF4444),
                info: Color(0xFF60A5FA),
                textPrimary: Color(0xFFFEFCE8),
                textSecondary: Color(0xFFFEF08A),
                textMuted: Color(0xFFD6C278),
              )
            : _lightVariant(
                accent: const Color(0xFFB45309),
                secondary: const Color(0xFFCA8A04),
                bg: const Color(0xFFFFFBEB),
              );
    }
  }

  static LifeOsColors _lightVariant({
    required Color accent,
    required Color secondary,
    required Color bg,
  }) {
    return LifeOsColors(
      background: bg,
      surface: const Color(0xFFFFFFFF),
      surfaceElevated: const Color(0xFFF1F5F9),
      border: const Color(0xFFE2E8F0),
      accent: accent,
      accentSecondary: secondary,
      success: const Color(0xFF059669),
      warning: const Color(0xFFD97706),
      danger: const Color(0xFFDC2626),
      info: const Color(0xFF2563EB),
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF334155),
      textMuted: const Color(0xFF64748B),
    );
  }

  static ThemeData buildTheme(AppThemeId id, {required bool isDark}) {
    final c = paletteFor(id, isDark: isDark);
    final scheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: c.accent,
      onPrimary: isDark && id == AppThemeId.premiumGold
          ? const Color(0xFF14110B)
          : Colors.white,
      secondary: c.accentSecondary,
      onSecondary: Colors.white,
      error: c.danger,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.textPrimary,
      surfaceContainerHighest: c.surfaceElevated,
      outline: c.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.border,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: c.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceElevated,
        hintStyle: TextStyle(color: c.textMuted),
        labelStyle: TextStyle(color: c.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceElevated,
        selectedColor: c.accent.withValues(alpha: 0.22),
        labelStyle: TextStyle(color: c.textPrimary, fontSize: 12.5),
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: c.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surfaceElevated,
        contentTextStyle: TextStyle(color: c.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, letterSpacing: -0.6),
        headlineMedium: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        titleLarge: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: c.textPrimary),
        bodyMedium: TextStyle(color: c.textSecondary),
        bodySmall: TextStyle(color: c.textMuted),
      ),
    );
  }
}

extension LifeOsColorsContext on BuildContext {
  LifeOsColors get lifeColors => Theme.of(this).extension<LifeOsColors>()!;
}
