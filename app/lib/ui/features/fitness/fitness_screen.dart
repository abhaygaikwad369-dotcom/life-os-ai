import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class FitnessScreen extends StatelessWidget {
  const FitnessScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final entries = [...repo.data.fitnessEntries]
      ..sort((a, b) => b.date.compareTo(a.date));
    final latest = entries.isNotEmpty ? entries.first : null;
    final weightPoints = entries
        .where((e) => e.weightKg != null)
        .toList()
        .reversed
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Health & Fitness'),
        actions: [
          IconButton(
            tooltip: 'Log Daily Entry',
            onPressed: () => _openLogDialog(context),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          LifeCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: c.info),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'General wellness tracking only — not medical advice or diagnosis.',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (latest != null)
            Row(
              children: [
                Expanded(child: _tile(c, 'Water', '${latest.waterLiters} L', Icons.water_drop_rounded, c.info)),
                const SizedBox(width: 8),
                Expanded(child: _tile(c, 'Sleep', '${latest.sleepHours} h', Icons.bedtime_rounded, c.accent)),
                const SizedBox(width: 8),
                Expanded(child: _tile(c, 'Steps', '${latest.steps}', Icons.directions_walk_rounded, c.success)),
              ],
            ),
          const SizedBox(height: 12),
          if (weightPoints.length >= 2)
            LifeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Weight Trend (kg)'),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 160,
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: true, drawVerticalLine: false),
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(
                          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            isCurved: true,
                            color: c.success,
                            barWidth: 3,
                            spots: [
                              for (var i = 0; i < weightPoints.length; i++)
                                FlSpot(i.toDouble(), weightPoints[i].weightKg!),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          SectionHeader(
            title: 'Fitness Logs (${entries.length})',
            actionLabel: '+ Log Day',
            onAction: () => _openLogDialog(context),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            EmptyStateCard(
              icon: Icons.fitness_center_rounded,
              title: 'No fitness entries logged',
              message: 'Track workouts, water, sleep, steps, weight, and rest days.',
              actionLabel: 'Log Today',
              onAction: () => _openLogDialog(context),
            )
          else
            ...entries.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LifeCard(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      Icon(
                        e.isRestDay ? Icons.hotel_rounded : Icons.fitness_center_rounded,
                        color: e.isRestDay ? c.info : c.success,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${e.date} · ${e.isRestDay ? "Rest Day" : (e.workoutType.isEmpty ? "Workout" : e.workoutType)}',
                              style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${e.workoutMinutes}m · ${e.waterLiters}L water · ${e.sleepHours}h sleep · ${e.steps} steps${e.weightKg != null ? " · ${e.weightKg}kg" : ""}',
                              style: TextStyle(color: c.textMuted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                        onPressed: () => repo.deleteFitnessEntry(e.id),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openLogDialog(context),
        backgroundColor: c.accent,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _tile(LifeOsColors c, String label, String val, IconData icon, Color color) => LifeCard(
    padding: const EdgeInsets.all(12),
    child: Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(val, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, fontSize: 15)),
        Text(label, style: TextStyle(color: c.textMuted, fontSize: 11)),
      ],
    ),
  );

  Future<void> _openLogDialog(BuildContext context) async {
    final typeCtrl = TextEditingController(text: 'Strength & Cardio');
    final minCtrl = TextEditingController(text: '45');
    final waterCtrl = TextEditingController(text: '2.5');
    final sleepCtrl = TextEditingController(text: '7.5');
    final stepsCtrl = TextEditingController(text: '7000');
    final weightCtrl = TextEditingController();
    var isRest = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Log Health & Fitness'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rest Day'),
                  value: isRest,
                  onChanged: (v) => setD(() => isRest = v),
                ),
                if (!isRest) ...[
                  TextField(controller: typeCtrl, decoration: const InputDecoration(labelText: 'Workout Type')),
                  const SizedBox(height: 8),
                  TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duration (min)')),
                  const SizedBox(height: 8),
                ],
                TextField(controller: waterCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Water (Litres)')),
                const SizedBox(height: 8),
                TextField(controller: sleepCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Sleep (Hours)')),
                const SizedBox(height: 8),
                TextField(controller: stepsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Walking Steps')),
                const SizedBox(height: 8),
                TextField(controller: weightCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Weight kg (optional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await repo.addFitnessEntry(
                  FitnessEntry(
                    id: const Uuid().v4(),
                    date: dateKey(DateTime.now()),
                    workoutType: isRest ? 'Rest' : typeCtrl.text.trim(),
                    workoutMinutes: isRest ? 0 : (int.tryParse(minCtrl.text) ?? 0),
                    waterLiters: double.tryParse(waterCtrl.text) ?? 0,
                    sleepHours: double.tryParse(sleepCtrl.text) ?? 0,
                    steps: int.tryParse(stepsCtrl.text) ?? 0,
                    weightKg: double.tryParse(weightCtrl.text.trim()),
                    isRestDay: isRest,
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
    typeCtrl.dispose();
    minCtrl.dispose();
    waterCtrl.dispose();
    sleepCtrl.dispose();
    stepsCtrl.dispose();
    weightCtrl.dispose();
  }
}
