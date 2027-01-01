import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/entities.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../../domain/use_cases/calculations.dart';
import '../../core/widgets.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  String _tab = 'Overview'; // Overview | Transactions | Debts & Subs

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    final data = widget.repo.data;
    final curr = widget.repo.user?.currencySymbol ?? '₹';
    final now = DateTime.now();
    final fin = FinanceMetrics.summarizeMonth(data, year: now.year, month: now.month);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance (₹)'),
        actions: [
          IconButton(
            tooltip: 'Budget & Savings Targets',
            onPressed: () => _editTargets(),
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'Add Transaction',
            onPressed: () => _addTransaction(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Overview', label: Text('Overview')),
              ButtonSegment(value: 'Transactions', label: Text('Ledger')),
              ButtonSegment(value: 'Debts', label: Text('Debt & Subs')),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
          const SizedBox(height: 14),
          if (_tab == 'Overview') _buildOverview(c, fin, curr),
          if (_tab == 'Transactions') _buildLedger(c, data, curr),
          if (_tab == 'Debts') _buildDebtsAndSubs(c, data, curr),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addTransaction(),
        backgroundColor: c.accent,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildOverview(LifeOsColors c, FinanceSummary fin, String curr) {
    String f(num v) => ReportBuilder.formatInr(v, symbol: curr);
    final colors = [c.accent, c.info, c.success, c.warning, c.danger, c.accentSecondary];
    final entries = fin.categoryExpenses.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LifeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Savings Goal Progress', style: TextStyle(color: c.textMuted, fontSize: 12.5)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(f(widget.repo.data.financeSettings.savingsGoal), style: TextStyle(color: c.textPrimary, fontSize: 22, fontWeight: FontWeight.w800)),
                  Text(
                    fin.savingsGoalPercent == null ? 'Not set' : '${fin.savingsGoalPercent!.round()}%',
                    style: TextStyle(color: c.success, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: ((fin.savingsGoalPercent ?? 0) / 100).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: c.surfaceElevated,
                  color: c.success,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _kpi(c, 'Income', f(fin.income), c.success)),
                  Expanded(child: _kpi(c, 'Expenses', f(fin.expenses), c.danger)),
                  Expanded(child: _kpi(c, 'Net Savings', f(fin.netSavings), c.info)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Savings Rate: ${fin.savingsRate?.toStringAsFixed(1) ?? "N/A"}%  ·  Budget Used: ${fin.budgetUtilization?.toStringAsFixed(0) ?? "N/A"}%',
                style: TextStyle(color: c.textSecondary, fontSize: 12.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LifeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Emergency Fund'),
              const SizedBox(height: 6),
              Text(
                '${f(widget.repo.data.financeSettings.emergencyFundCurrent)} / ${f(widget.repo.data.financeSettings.emergencyFundTarget)} (${fin.emergencyFundPercent?.round() ?? 0}%)',
                style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: ((fin.emergencyFundPercent ?? 0) / 100).clamp(0, 1),
                  minHeight: 7,
                  backgroundColor: c.surfaceElevated,
                  color: c.info,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LifeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Category-Wise Expenses'),
              const SizedBox(height: 12),
              if (entries.isEmpty)
                Text('No expenses recorded this month.', style: TextStyle(color: c.textMuted))
              else
                SizedBox(
                  height: 180,
                  child: Row(
                    children: [
                      Expanded(
                        child: PieChart(
                          PieChartData(
                            centerSpaceRadius: 36,
                            sections: List.generate(entries.length, (i) {
                              final e = entries[i];
                              return PieChartSectionData(
                                value: e.value,
                                color: colors[i % colors.length],
                                radius: 26,
                                title: '',
                              );
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: List.generate(entries.length, (i) {
                            final e = entries[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[i % colors.length], shape: BoxShape.circle)),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12))),
                                  Text(f(e.value), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Privacy: No bank accounts are linked without explicit authorization. All records remain private to your account.',
          style: TextStyle(color: c.textMuted, fontSize: 11.5),
        ),
      ],
    );
  }

  Widget _kpi(LifeOsColors c, String label, String value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: c.textMuted, fontSize: 11.5)),
      Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 15)),
    ],
  );

  Widget _buildLedger(LifeOsColors c, LifeOsData data, String curr) {
    if (data.transactions.isEmpty) {
      return EmptyStateCard(
        icon: Icons.receipt_long_rounded,
        title: 'No transactions yet',
        message: 'Record income, expenses, or savings in Indian Rupees (₹).',
        actionLabel: 'Add Transaction',
        onAction: () => _addTransaction(),
      );
    }
    return Column(
      children: data.transactions.map((t) {
        final col = t.type == TransactionType.income
            ? c.success
            : t.type == TransactionType.savings
                ? c.info
                : c.danger;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LifeCard(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Icon(
                  t.type == TransactionType.income ? Icons.south_west_rounded : Icons.north_east_rounded,
                  color: col,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600)),
                      Text('${t.category} · ${DateFormat("d MMM yyyy").format(t.date)}', style: TextStyle(color: c.textMuted, fontSize: 11.5)),
                    ],
                  ),
                ),
                Text(
                  '${t.type == TransactionType.expense ? "-" : "+"}${ReportBuilder.formatInr(t.amount, symbol: curr)}',
                  style: TextStyle(color: col, fontWeight: FontWeight.w800),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
                  onPressed: () => widget.repo.deleteTransaction(t.id),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDebtsAndSubs(LifeOsColors c, LifeOsData data, String curr) {
    final totalSub = data.subscriptions.fold<double>(0, (s, x) => s + x.monthlyCost);
    final totalDebt = data.debts.fold<double>(0, (s, x) => s + x.remainingAmount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Debts (${ReportBuilder.formatInr(totalDebt, symbol: curr)})',
          actionLabel: 'Add Debt',
          onAction: () => _addDebt(),
        ),
        const SizedBox(height: 8),
        if (data.debts.isEmpty)
          Text('No debts recorded.', style: TextStyle(color: c.textMuted))
        else
          ...data.debts.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LifeCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.name, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
                        Text('Remaining: ${ReportBuilder.formatInr(d.remainingAmount, symbol: curr)} / ${ReportBuilder.formatInr(d.totalAmount, symbol: curr)}', style: TextStyle(color: c.textMuted, fontSize: 12)),
                      ],
                    ),
                    IconButton(onPressed: () => widget.repo.deleteDebt(d.id), icon: const Icon(Icons.delete_outline_rounded)),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Subscriptions (${ReportBuilder.formatInr(totalSub, symbol: curr)}/mo)',
          actionLabel: 'Add Sub',
          onAction: () => _addSubscription(),
        ),
        const SizedBox(height: 8),
        if (data.subscriptions.isEmpty)
          Text('No subscriptions recorded.', style: TextStyle(color: c.textMuted))
        else
          ...data.subscriptions.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LifeCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
                        Text('Renews day ${s.renewalDay} · ${ReportBuilder.formatInr(s.monthlyCost, symbol: curr)}/mo', style: TextStyle(color: c.textMuted, fontSize: 12)),
                      ],
                    ),
                    IconButton(onPressed: () => widget.repo.deleteSubscription(s.id), icon: const Icon(Icons.delete_outline_rounded)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _addTransaction() async {
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var type = TransactionType.expense;
    var cat = 'Food';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Transaction (₹)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<TransactionType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: TransactionType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.label))).toList(),
                onChanged: (v) => setD(() => type = v ?? type),
              ),
              const SizedBox(height: 8),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 8),
              TextField(controller: amtCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (₹)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: cat,
                decoration: const InputDecoration(labelText: 'Category'),
                items: ['Food', 'Housing', 'Transport', 'Education', 'Health', 'Shopping', 'Bills', 'Income', 'Emergency Fund', 'Other']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => setD(() => cat = v ?? cat),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                if (titleCtrl.text.trim().isNotEmpty && amt > 0) {
                  await widget.repo.addTransaction(
                    FinancialTransaction(
                      id: const Uuid().v4(),
                      title: titleCtrl.text.trim(),
                      amount: amt,
                      type: type,
                      category: cat,
                      date: DateTime.now(),
                    ),
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    amtCtrl.dispose();
  }

  Future<void> _editTargets() async {
    final s = widget.repo.data.financeSettings;
    final budgetCtrl = TextEditingController(text: s.monthlyBudget.toString());
    final savCtrl = TextEditingController(text: s.savingsGoal.toString());
    final emTCtrl = TextEditingController(text: s.emergencyFundTarget.toString());
    final emCCtrl = TextEditingController(text: s.emergencyFundCurrent.toString());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finance Targets (₹)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: budgetCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Budget (₹)')),
              const SizedBox(height: 8),
              TextField(controller: savCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Savings Goal (₹)')),
              const SizedBox(height: 8),
              TextField(controller: emTCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Emergency Fund Target (₹)')),
              const SizedBox(height: 8),
              TextField(controller: emCCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Emergency Fund Current (₹)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await widget.repo.updateFinanceSettings(
                FinanceSettings(
                  monthlyBudget: double.tryParse(budgetCtrl.text) ?? s.monthlyBudget,
                  savingsGoal: double.tryParse(savCtrl.text) ?? s.savingsGoal,
                  emergencyFundTarget: double.tryParse(emTCtrl.text) ?? s.emergencyFundTarget,
                  emergencyFundCurrent: double.tryParse(emCCtrl.text) ?? s.emergencyFundCurrent,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    budgetCtrl.dispose();
    savCtrl.dispose();
    emTCtrl.dispose();
    emCCtrl.dispose();
  }

  Future<void> _addDebt() async {
    final nameCtrl = TextEditingController();
    final totCtrl = TextEditingController();
    final remCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Debt Record'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 8),
            TextField(controller: totCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Amount (₹)')),
            const SizedBox(height: 8),
            TextField(controller: remCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Remaining (₹)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final tot = double.tryParse(totCtrl.text) ?? 0;
              final rem = double.tryParse(remCtrl.text) ?? tot;
              if (nameCtrl.text.trim().isNotEmpty && tot > 0) {
                await widget.repo.addDebt(
                  DebtRecord(id: const Uuid().v4(), name: nameCtrl.text.trim(), totalAmount: tot, remainingAmount: rem),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    totCtrl.dispose();
    remCtrl.dispose();
  }

  Future<void> _addSubscription() async {
    final nameCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final dayCtrl = TextEditingController(text: '1');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Subscription'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Service Name')),
            const SizedBox(height: 8),
            TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Cost (₹)')),
            const SizedBox(height: 8),
            TextField(controller: dayCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Renewal Day (1-31)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final cost = double.tryParse(costCtrl.text) ?? 0;
              final day = (int.tryParse(dayCtrl.text) ?? 1).clamp(1, 31);
              if (nameCtrl.text.trim().isNotEmpty && cost > 0) {
                await widget.repo.addSubscription(
                  SubscriptionRecord(id: const Uuid().v4(), name: nameCtrl.text.trim(), monthlyCost: cost, renewalDay: day),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    costCtrl.dispose();
    dayCtrl.dispose();
  }
}
