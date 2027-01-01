import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  String _mode = 'Pomodoro';
  int _totalSeconds = 25 * 60;
  int _remainingSeconds = 25 * 60;
  bool _running = false;
  Timer? _timer;
  final _labelCtrl = TextEditingController(text: 'Deep Work Session');

  @override
  void dispose() {
    _timer?.cancel();
    _labelCtrl.dispose();
    super.dispose();
  }

  void _selectPreset(String mode, int minutes) {
    _timer?.cancel();
    setState(() {
      _mode = mode;
      _totalSeconds = minutes * 60;
      _remainingSeconds = minutes * 60;
      _running = false;
    });
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() {
          _remainingSeconds = 0;
          _running = false;
        });
        await widget.repo.logFocusSession(
          FocusSession(
            id: const Uuid().v4(),
            label: _labelCtrl.text.trim().isEmpty ? _mode : _labelCtrl.text.trim(),
            minutes: (_totalSeconds / 60).round().clamp(1, 300),
            recordedAt: DateTime.now(),
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Focus session completed and logged!')),
          );
        }
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String _format(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final sessions = widget.repo.data.focusSessions;
    final pct = _totalSeconds == 0 ? 0.0 : (_remainingSeconds / _totalSeconds) * 100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Timer'),
        actions: [
          TextButton.icon(
            onPressed: () => _openManualLog(isDistraction: true),
            icon: Icon(Icons.warning_amber_rounded, color: c.warning, size: 18),
            label: const Text('Log Distraction'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Pomodoro', label: Text('Pomodoro')),
              ButtonSegment(value: 'Study', label: Text('Study 50m')),
              ButtonSegment(value: 'Custom', label: Text('Quick 15m')),
            ],
            selected: {_mode},
            onSelectionChanged: (s) {
              final m = s.first;
              _selectPreset(m, m == 'Study' ? 50 : (m == 'Custom' ? 15 : 25));
            },
          ),
          const SizedBox(height: 20),
          LifeCard(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            child: Column(
              children: [
                TextField(
                  controller: _labelCtrl,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    labelText: 'Session Label',
                    prefixIcon: Icon(Icons.edit_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                GlowProgressRing(
                  percent: pct,
                  centerValue: _format(_remainingSeconds),
                  centerLabel: _running ? 'Focus Active' : 'Focus Time',
                  subLabel: _mode,
                  size: 210,
                  strokeWidth: 15,
                  ringColor: _running ? c.success : c.accentSecondary,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _selectPreset(_mode, _totalSeconds ~/ 60),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reset'),
                    ),
                    const SizedBox(width: 12),
                    GradientButton(
                      label: _running ? 'Pause' : 'Start Focus',
                      icon: _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      fullWidth: false,
                      onPressed: _toggleTimer,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _selectPreset('Short Break', 5),
                        child: const Text('Short Break · 5m'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _selectPreset('Long Break', 15),
                        child: const Text('Long Break · 15m'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _openManualLog(isDistraction: false),
            icon: const Icon(Icons.add_circle_outline_rounded),
            label: const Text('Manually Log Completed Focus Session'),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Recent Time Logs (${sessions.length})',
            subtitle: 'Manual & timer entries are tagged as manual source',
          ),
          const SizedBox(height: 8),
          if (sessions.isEmpty)
            Text('No sessions logged yet.', style: TextStyle(color: c.textMuted))
          else
            ...sessions.take(15).map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LifeCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        s.isDistraction ? Icons.phonelink_erase_rounded : Icons.timer_rounded,
                        color: s.isDistraction ? c.danger : c.success,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.label, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600)),
                            Text(
                              '${s.minutes} min · ${s.isDistraction ? "Distraction" : "Productive"} · ${s.source}',
                              style: TextStyle(color: c.textMuted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                        onPressed: () => widget.repo.deleteFocusSession(s.id),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openManualLog({required bool isDistraction}) async {
    final lbl = TextEditingController(text: isDistraction ? 'Social media' : 'Study block');
    final minCtrl = TextEditingController(text: '30');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isDistraction ? 'Log Distraction Time' : 'Log Focus Session'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: lbl, decoration: const InputDecoration(labelText: 'Activity Label')),
            const SizedBox(height: 10),
            TextField(
              controller: minCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Minutes'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final mins = int.tryParse(minCtrl.text.trim()) ?? 0;
              if (mins > 0) {
                await widget.repo.logFocusSession(
                  FocusSession(
                    id: const Uuid().v4(),
                    label: lbl.text.trim().isEmpty ? (isDistraction ? 'Distraction' : 'Focus') : lbl.text.trim(),
                    minutes: mins.clamp(1, 720),
                    recordedAt: DateTime.now(),
                    isDistraction: isDistraction,
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Log'),
          ),
        ],
      ),
    );
    lbl.dispose();
    minCtrl.dispose();
  }
}
