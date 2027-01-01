import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../data/services/export_helper.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../../domain/use_cases/calculations.dart';
import '../../core/widgets.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _range = 'Week'; // Week | Month | Year

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final data = widget.repo.data;
    final user = widget.repo.user!;
    final now = DateTime.now();
    final score = widget.repo.lifeScore;

    final daysCount = switch (_range) {
      'Month' => 30,
      'Year' => 90,
      _ => 7,
    };
    final start = now.subtract(Duration(days: daysCount - 1));
    final prevStart = start.subtract(Duration(days: daysCount));
    final prevEnd = start.subtract(const Duration(days: 1));

    final currHabitPct = HabitMetrics.periodConsistency(data.habits, data.habitLogs, start, now);
    final prevHabitPct = HabitMetrics.periodConsistency(data.habits, data.habitLogs, prevStart, prevEnd);
    final delta = (currHabitPct != null && prevHabitPct != null) ? currHabitPct - prevHabitPct : null;

    final timeSummary = TimeMetrics.summarizeRange(
      data,
      start: start,
      end: now,
      dailyAvailableMinutes: user.dailyAvailableMinutes,
    );
    final fin = FinanceMetrics.summarizeMonth(data, year: now.year, month: now.month);

    final chartSpots = <FlSpot>[];
    final chartLabels = <String>[];
    if (_range == 'Week') {
      for (var i = 0; i < 7; i++) {
        final d = now.subtract(Duration(days: 6 - i));
        final s = HabitMetrics.dailyStats(data.habits, data.habitLogs, d);
        chartSpots.add(FlSpot(i.toDouble(), s.completionRate ?? 0));
        chartLabels.add(DateFormat('E').format(d).substring(0, 2));
      }
    } else {
      final bucketSize = _range == 'Month' ? 5 : 15;
      final buckets = _range == 'Month' ? 6 : 6;
      for (var i = 0; i < buckets; i++) {
        final bEnd = now.subtract(Duration(days: (buckets - 1 - i) * bucketSize));
        final bStart = bEnd.subtract(Duration(days: bucketSize - 1));
        final pct = HabitMetrics.periodConsistency(data.habits, data.habitLogs, bStart, bEnd);
        chartSpots.add(FlSpot(i.toDouble(), pct ?? 0));
        chartLabels.add(DateFormat('d/M').format(bEnd));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(
            tooltip: 'Customize Life Score Weights',
            onPressed: () => _openWeightsDialog(),
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'Export CSV Report',
            onPressed: () => showExportPreviewDialog(
              context,
              title: 'LIFE OS AI — CSV Report',
              content: ReportBuilder.buildCsvSummary(data, user),
              extraNote: 'Generated strictly from recorded workspace data.',
            ),
            icon: const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Week', label: Text('Week')),
              ButtonSegment(value: 'Month', label: Text('Month')),
              ButtonSegment(value: 'Year', label: Text('Year (90d)')),
            ],
            selected: {_range},
            onSelectionChanged: (s) => setState(() => _range = s.first),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: LifeCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Habit Consistency', style: TextStyle(color: c.textMuted, fontSize: 12)),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            currHabitPct == null ? '—' : '${currHabitPct.round()}%',
                            style: TextStyle(color: c.textPrimary, fontSize: 26, fontWeight: FontWeight.w800),
                          ),
                          if (delta != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '${delta >= 0 ? "+" : ""}${delta.round()}%',
                              style: TextStyle(
                                color: delta >= 0 ? c.success : c.danger,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        prevHabitPct == null ? 'No prior period data' : 'vs ${prevHabitPct.round()}% previous',
                        style: TextStyle(color: c.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LifeCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tracked Focus', style: TextStyle(color: c.textMuted, fontSize: 12)),
                      const SizedBox(height: 6),
                      Text(
                        '${(timeSummary.productiveMinutes / 60).toStringAsFixed(1)}h',
                        style: TextStyle(color: c.info, fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'Distraction: ${(timeSummary.distractionMinutes / 60).toStringAsFixed(1)}h',
                        style: TextStyle(color: c.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LifeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(
                  title: 'Consistency Trend',
                  subtitle: 'Scheduled habits only (actual recorded logs)',
                ),
                const SizedBox(height: 16),
                if (data.habits.isEmpty)
                  Text(
                    'Add habits and log completions to view real performance trends.',
                    style: TextStyle(color: c.textMuted),
                  )
                else
                  SizedBox(
                    height: 190,
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: 100,
                        gridData: FlGridData(
                          show: true,
                          horizontalInterval: 25,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: c.border.withValues(alpha: 0.6),
                            strokeWidth: 1,
                          ),
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 36,
                              interval: 25,
                              getTitlesWidget: (v, _) => Text(
                                '${v.toInt()}%',
                                style: TextStyle(color: c.textMuted, fontSize: 10),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              getTitlesWidget: (v, _) {
                                final i = v.toInt();
                                if (i < 0 || i >= chartLabels.length) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    chartLabels[i],
                                    style: TextStyle(color: c.textMuted, fontSize: 10),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: chartSpots,
                            isCurved: true,
                            color: c.accent,
                            barWidth: 3.2,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: c.accent.withValues(alpha: 0.16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          LifeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Life Performance Index',
                  subtitle: score.isComplete
                      ? 'All weighted pillars recorded'
                      : 'Incomplete score — missing pillars are never treated as zero',
                  actionLabel: 'Weights',
                  onAction: () => _openWeightsDialog(),
                ),
                const SizedBox(height: 14),
                Center(
                  child: GlowProgressRing(
                    percent: score.score,
                    centerValue: score.score == null ? '—' : '${score.score!.round()}%',
                    centerLabel: score.score == null
                        ? 'Incomplete'
                        : score.isComplete
                            ? 'Balanced'
                            : 'Partial',
                    subLabel: '${score.recordedWeight.round()}/${score.totalWeight.round()}% wt',
                    size: 150,
                  ),
                ),
                const SizedBox(height: 16),
                ...score.components.map((comp) {
                  final barColor = comp.score == null
                      ? c.border
                      : comp.score! >= 75
                          ? c.success
                          : comp.score! >= 50
                              ? c.warning
                              : c.danger;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${comp.label} (${comp.weight.round()}%)',
                              style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            Text(
                              comp.score == null ? 'Incomplete' : '${comp.score!.round()}%',
                              style: TextStyle(color: comp.score == null ? c.textMuted : barColor, fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: comp.score == null ? 0 : (comp.score! / 100).clamp(0, 1),
                            minHeight: 7,
                            backgroundColor: c.surfaceElevated,
                            color: barColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(comp.explanation, style: TextStyle(color: c.textMuted, fontSize: 11)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          LifeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(
                  title: 'Monthly Financial Snapshot',
                  subtitle: 'Actual recorded INR transactions',
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _miniStat(c, 'Income', ReportBuilder.formatInr(fin.income, symbol: user.currencySymbol), c.success)),
                    Expanded(child: _miniStat(c, 'Expenses', ReportBuilder.formatInr(fin.expenses, symbol: user.currencySymbol), c.danger)),
                    Expanded(child: _miniStat(c, 'Net Savings', ReportBuilder.formatInr(fin.netSavings, symbol: user.currencySymbol), c.info)),
                  ],
                ),
                if (fin.savingsRate != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Savings rate: ${fin.savingsRate!.toStringAsFixed(1)}%${fin.budgetUtilization != null ? " · Budget used: ${fin.budgetUtilization!.toStringAsFixed(0)}%" : ""}',
                    style: TextStyle(color: c.textSecondary, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          LifeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(
                  title: 'Key Observations (Calculated)',
                  subtitle: 'Strictly derived from your recorded records — not AI output',
                ),
                const SizedBox(height: 8),
                if (score.observations.isEmpty)
                  Text('Record data in any module to generate deterministic insights.', style: TextStyle(color: c.textMuted))
                else
                  ...score.observations.map(
                    (o) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.insights_rounded, size: 16, color: c.accent),
                          const SizedBox(width: 8),
                          Expanded(child: Text(o, style: TextStyle(color: c.textSecondary, fontSize: 13))),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final bytes = await ReportBuilder.buildPdfReport(data, user, score);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('PDF report generated successfully (${(bytes.length / 1024).toStringAsFixed(1)} KB).'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                      label: const Text('Generate PDF Report'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showExportPreviewDialog(
                        context,
                        title: 'CSV Performance Export',
                        content: ReportBuilder.buildCsvSummary(data, user),
                      ),
                      icon: const Icon(Icons.table_chart_outlined, size: 18),
                      label: const Text('Export CSV'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(LifeOsColors c, String label, String val, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: c.textMuted, fontSize: 11.5)),
        const SizedBox(height: 2),
        Text(val, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 15)),
      ],
    );
  }

  Future<void> _openWeightsDialog() async {
    var w = widget.repo.data.scoreWeights;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          Widget slider(String label, double value, ValueChanged<double> onChanged) {
            return Row(
              children: [
                SizedBox(width: 96, child: Text(label, style: const TextStyle(fontSize: 12.5))),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 50,
                    divisions: 10,
                    value: value.clamp(0, 50),
                    onChanged: onChanged,
                  ),
                ),
                SizedBox(width: 34, child: Text('${value.round()}%')),
              ],
            );
          }

          return AlertDialog(
            title: Text('Life Score Weights (Total: ${w.total.round()}%)'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  slider('Goals', w.goals, (v) => setState(() => w = w.copyWith(goals: v))),
                  slider('Habits', w.habits, (v) => setState(() => w = w.copyWith(habits: v))),
                  slider('Tasks', w.tasks, (v) => setState(() => w = w.copyWith(tasks: v))),
                  slider('Learning', w.learning, (v) => setState(() => w = w.copyWith(learning: v))),
                  slider('Time Mgmt.', w.timeManagement, (v) => setState(() => w = w.copyWith(timeManagement: v))),
                  slider('Finance', w.finance, (v) => setState(() => w = w.copyWith(finance: v))),
                  slider('Fitness', w.fitness, (v) => setState(() => w = w.copyWith(fitness: v))),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => setState(() => w = const LifeScoreWeights()),
                child: const Text('Reset Default'),
              ),
              ElevatedButton(
                onPressed: () async {
                  await widget.repo.setScoreWeights(w);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}
