import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/seed_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/financial_math.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/banking_data_provider.dart';
import '../../widgets/common_widgets.dart';

class EmiCalculatorScreen extends StatefulWidget {
  const EmiCalculatorScreen({
    super.key,
    this.initialLoanType = 'Home',
    this.initialAmount = 1000000,
    this.initialRate = 7.50,
    this.initialTenureMonths = 60,
  });

  final String initialLoanType;
  final double initialAmount;
  final double initialRate;
  final int initialTenureMonths;

  @override
  State<EmiCalculatorScreen> createState() => _EmiCalculatorScreenState();
}

class _EmiCalculatorScreenState extends State<EmiCalculatorScreen> {
  late String _loanType;
  late double _principal;
  late double _annualRate;
  late int _tenureMonths;
  DateTime _firstPaymentDate =
      DateTime(DateTime.now().year, DateTime.now().month + 1, 1);

  final _principalController = TextEditingController();
  final _rateController = TextEditingController();

  // Custom daily interest calculator (preserved from index.html)
  final _outstandingController = TextEditingController();
  DateTime _interestStartDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _plannedPayDate = DateTime.now();
  DailyInterestEstimate? _dailyEstimate;

  bool _showFullSchedule = false;

  @override
  void initState() {
    super.initState();
    _loanType = widget.initialLoanType;
    _principal = widget.initialAmount;
    _annualRate = widget.initialRate;
    _tenureMonths = widget.initialTenureMonths;
    _principalController.text = _principal.round().toString();
    _rateController.text = _annualRate.toStringAsFixed(2);
    _outstandingController.text = _principal.round().toString();
  }

  @override
  void dispose() {
    _principalController.dispose();
    _rateController.dispose();
    _outstandingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banking = context.watch<BankingDataProvider>();
    final auth = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final summary = FinancialMath.buildSchedule(
      principal: _principal,
      annualRatePercent: _annualRate,
      tenureMonths: _tenureMonths,
      firstPaymentDate: _firstPaymentDate,
    );

    final principalRatio = summary.totalRepayment > 0
        ? summary.principal / summary.totalRepayment
        : 1.0;

    final rowsToDisplay = _showFullSchedule
        ? summary.schedule
        : summary.schedule.take(12).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('EMI Calculator'),
        actions: [
          IconButton(
            tooltip: 'Save calculation',
            onPressed: () async {
              final best = banking.lowestRateBank(_loanType);
              await banking.saveEmiCalculation(
                userId: auth.userId,
                bankName: best?.name,
                loanType: _loanType,
                summary: summary,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('EMI calculation saved to your history.'),
                ),
              );
            },
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
          IconButton(
            tooltip: 'Share EMI summary',
            onPressed: () => _shareReport(summary),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          // Inputs Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _loanType,
                    decoration: const InputDecoration(
                      labelText: 'Loan Category (loads lowest indicative rate)',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: BankBridgeSeedData.loanCategories.keys
                        .map((k) => DropdownMenuItem(value: k, child: Text('$k Loan')))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final bestRate =
                          banking.lowestRateBank(v)?.rateForLoan(v) ?? _annualRate;
                      setState(() {
                        _loanType = v;
                        _annualRate = bestRate;
                        _rateController.text = bestRate.toStringAsFixed(2);
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _principalController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Principal Amount (₹)',
                      prefixIcon: Icon(Icons.currency_rupee_rounded),
                    ),
                    onChanged: (v) {
                      final parsed = double.tryParse(v.replaceAll(',', '').trim());
                      if (parsed != null && parsed > 0) {
                        setState(() => _principal = parsed.clamp(1000, 100000000));
                      }
                    },
                  ),
                  Slider(
                    value: _principal.clamp(50000, 10000000),
                    min: 50000,
                    max: 10000000,
                    divisions: 100,
                    activeColor: BrandColors.navy,
                    onChanged: (v) {
                      final rounded = (v / 25000).round() * 25000.0;
                      setState(() {
                        _principal = rounded;
                        _principalController.text = rounded.round().toString();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _rateController,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Interest Rate (% p.a.)',
                            prefixIcon: Icon(Icons.percent_rounded),
                          ),
                          onChanged: (v) {
                            final parsed = double.tryParse(v.trim());
                            if (parsed != null && parsed >= 0 && parsed <= 40) {
                              setState(() => _annualRate = parsed);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(
                            context,
                            initial: _firstPaymentDate,
                            onPicked: (d) => setState(() => _firstPaymentDate = d),
                          ),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'First Payment',
                              prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                            ),
                            child: Text(
                              AppFormatters.date(_firstPaymentDate),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Loan Duration',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${(_tenureMonths / 12).toStringAsFixed(_tenureMonths % 12 == 0 ? 0 : 1)} Years ($_tenureMonths mo)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: BrandColors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [12, 36, 60, 84, 120, 180, 240, 300, 360].map((m) {
                      final selected = _tenureMonths == m;
                      return ChoiceChip(
                        label: Text('${m ~/ 12}Y'),
                        selected: selected,
                        onSelected: (_) => setState(() => _tenureMonths = m),
                        selectedColor: BrandColors.navy,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : BrandColors.navy,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Summary Result Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [BrandColors.navyDark, BrandColors.navy],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Text(
                  'MONTHLY EMI',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.inr(summary.monthlyEmi),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                // Principal vs Interest split bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 12,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (principalRatio * 1000).round().clamp(1, 999),
                          child: Container(color: BrandColors.greenLight),
                        ),
                        Expanded(
                          flex: ((1 - principalRatio) * 1000)
                              .round()
                              .clamp(1, 999),
                          child: Container(color: BrandColors.orange),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Principal ${(principalRatio * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(color: Color(0xFF86EFAC), fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Interest ${((1 - principalRatio) * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(color: BrandColors.orangeLight, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Total Interest',
                  value: AppFormatters.inr(summary.totalInterest),
                  valueColor: BrandColors.orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Total Repayment',
                  value: AppFormatters.inr(summary.totalRepayment),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'First EMI Date',
                  value: AppFormatters.date(summary.firstPaymentDate),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Last EMI Date',
                  value: AppFormatters.date(summary.lastPaymentDate),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Custom Payment-Date Interest Estimate (preserved from index.html)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Custom Payment-Date Interest Estimate',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Simple daily interest: Principal × Annual Rate × Days ÷ 365',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _outstandingController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Outstanding Principal (₹)',
                      prefixIcon: Icon(Icons.currency_rupee_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(
                            context,
                            initial: _interestStartDate,
                            onPicked: (d) => setState(() => _interestStartDate = d),
                          ),
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Start Date'),
                            child: Text(
                              AppFormatters.date(_interestStartDate),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(
                            context,
                            initial: _plannedPayDate,
                            onPicked: (d) => setState(() => _plannedPayDate = d),
                          ),
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Pay Date'),
                            child: Text(
                              AppFormatters.date(_plannedPayDate),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BrandColors.orange,
                    ),
                    onPressed: () {
                      final p = double.tryParse(
                        _outstandingController.text.replaceAll(',', '').trim(),
                      );
                      if (p == null || p <= 0 || _plannedPayDate.isBefore(_interestStartDate)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Enter a valid principal and pay date on/after start date.'),
                          ),
                        );
                        return;
                      }
                      setState(() {
                        _dailyEstimate = FinancialMath.calculateSimpleDailyInterest(
                          outstandingPrincipal: p,
                          annualRatePercent: _annualRate,
                          startDate: _interestStartDate,
                          plannedPayDate: _plannedPayDate,
                        );
                      });
                    },
                    child: const Text('Calculate Interest Up to Date'),
                  ),
                  if (_dailyEstimate != null) ...[
                    const SizedBox(height: 12),
                    NoticeBanner(
                      tone: NoticeTone.success,
                      title:
                          'Estimated Payable on ${AppFormatters.date(_dailyEstimate!.payDate)} (${_dailyEstimate!.days} days)',
                      message:
                          'Interest: ${AppFormatters.inr(_dailyEstimate!.interest, decimals: true)}\nTotal: ${AppFormatters.inr(_dailyEstimate!.totalPayable, decimals: true)}',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Complete Repayment Schedule Table
          SectionHeader(
            title: 'Repayment Schedule (${summary.tenureMonths} mo)',
            actionLabel: _showFullSchedule ? 'Show 12 mo' : 'Show all',
            onAction: () => setState(() => _showFullSchedule = !_showFullSchedule),
          ),
          const SizedBox(height: 10),
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  isDark ? BrandColors.darkSurfaceElevated : BrandColors.navy,
                ),
                headingTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                columns: const [
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('EMI')),
                  DataColumn(label: Text('Interest')),
                  DataColumn(label: Text('Principal')),
                  DataColumn(label: Text('Balance')),
                ],
                rows: rowsToDisplay
                    .map(
                      (row) => DataRow(
                        cells: [
                          DataCell(Text('${row.number}')),
                          DataCell(Text(AppFormatters.date(row.paymentDate))),
                          DataCell(Text(AppFormatters.inr(row.emi))),
                          DataCell(Text(AppFormatters.inr(row.interest))),
                          DataCell(Text(AppFormatters.inr(row.principal))),
                          DataCell(Text(AppFormatters.inr(row.balance))),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          if (!_showFullSchedule && summary.schedule.length > 12) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => setState(() => _showFullSchedule = true),
              child: Text('Expand all ${summary.schedule.length} monthly rows'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickDate(
    BuildContext context, {
    required DateTime initial,
    required void Function(DateTime) onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2065),
    );
    if (picked != null) onPicked(picked);
  }

  void _shareReport(EmiCalculationSummary s) {
    final text = StringBuffer()
      ..writeln('Bank Bridge India — EMI Report')
      ..writeln('Loan Type: $_loanType Loan')
      ..writeln('Principal: ${AppFormatters.inr(s.principal)}')
      ..writeln('Rate: ${s.annualRate.toStringAsFixed(2)}% p.a.')
      ..writeln('Tenure: ${s.tenureMonths} months')
      ..writeln('Monthly EMI: ${AppFormatters.inr(s.monthlyEmi)}')
      ..writeln('Total Interest: ${AppFormatters.inr(s.totalInterest)}')
      ..writeln('Total Repayment: ${AppFormatters.inr(s.totalRepayment)}')
      ..writeln('First EMI: ${AppFormatters.date(s.firstPaymentDate)}')
      ..writeln('Last EMI: ${AppFormatters.date(s.lastPaymentDate)}')
      ..writeln('\nNote: Estimate only. Verify final terms with your bank.');
    Share.share(text.toString(), subject: 'Bank Bridge India EMI Report');
  }
}
