import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/data/local_financial_store.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/financial_transaction.dart';
import '../../core/premium/premium_config.dart';
import '../../core/premium/premium_service.dart';
import '../premium/premium_screen.dart';

const _emailChannel = MethodChannel('com.metacrafts.smartmanager/email');

class BusesScreen extends StatefulWidget {
  const BusesScreen({super.key});

  @override
  State<BusesScreen> createState() => _BusesScreenState();
}

class _BusesScreenState extends State<BusesScreen> {
  static const _key = 'smart_manager_buses';
  final _store = LocalFinancialStore();
  List<String> _buses = [];
  Map<String, double> _totals = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final buses = prefs.getStringList(_key) ?? [];
    final transactions = await _store.getTransactions();
    final totals = <String, double>{};
    for (final item in transactions) {
      totals.update(
        item.busId,
        (value) =>
            value +
            (item.kind == TransactionKind.income ? item.amount : -item.amount),
        ifAbsent: () =>
            item.kind == TransactionKind.income ? item.amount : -item.amount,
      );
    }
    if (mounted) {
      setState(() {
        _buses = buses..sort();
        _totals = totals;
      });
    }
  }

  Future<void> _addBus() async {
    final controller = TextEditingController();
    final registration = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add a bus'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Registration number',
            hintText: 'T 123 ABC',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (registration == null || registration.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final updated = prefs.getStringList(_key) ?? [];
    if (!updated.any(
      (bus) => bus.toLowerCase() == registration.toLowerCase(),
    )) {
      updated.add(registration);
    }
    await prefs.setStringList(_key, updated);
    await _load();
  }

  Future<void> _deleteBus(String bus) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove bus?'),
        content: Text(
          '$bus will be removed from your fleet. Existing transactions will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final prefs = await SharedPreferences.getInstance();
    final buses = prefs.getStringList(_key) ?? []
      ..remove(bus);
    await prefs.setStringList(_key, buses);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'en_TZ',
      symbol: 'TZS ',
      decimalDigits: 0,
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('buses'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addBus,
        icon: const Icon(Icons.add),
        label: const Text('Add bus'),
      ),
      body: _buses.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.directions_bus_outlined, size: 52),
                    const SizedBox(height: 12),
                    const Text(
                      'No buses added yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Add your fleet to keep bus registrations organized alongside transactions.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _addBus,
                      icon: const Icon(Icons.add),
                      label: const Text('Add a bus'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _buses.length,
              itemBuilder: (context, index) {
                final bus = _buses[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.directions_bus),
                    ),
                    title: Text(
                      bus,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Net recorded: ${currency.format(_totals[bus] ?? 0)}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove bus',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteBus(bus),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _store = LocalFinancialStore();
  DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _end = DateTime.now();
  List<FinancialTransaction> _transactions = [];
  bool _loading = true;
  late PremiumService _premium;
  bool _premiumAttached = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_premiumAttached) return;
    _premiumAttached = true;
    _premium = PremiumScope.of(context);
    _premium.addListener(_onPremiumChanged);
  }

  void _onPremiumChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (_premiumAttached) _premium.removeListener(_onPremiumChanged);
    super.dispose();
  }

  /// All report outputs (print, share, email) go through this gate.
  Future<void> _withQuota(Future<void> Function() action) async {
    final allowed = await _premium.consumeReportQuota();
    if (!allowed) {
      _showUpgradeDialog();
      return;
    }
    await action();
  }

  void _showUpgradeDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.diamond_outlined),
        title: Text(context.tr('reportLimitReached')),
        content: Text(context.tr('reportLimitBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('maybeLater')),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PremiumScreen()));
            },
            icon: const Icon(Icons.diamond_outlined),
            label: Text(context.tr('goPremium')),
          ),
        ],
      ),
    );
  }

  Future<void> _load() async {
    final values = await _store.getTransactions();
    if (mounted) {
      setState(() {
        _transactions = values;
        _loading = false;
      });
    }
  }

  List<FinancialTransaction> get _period => _transactions
      .where(
        (item) =>
            !item.date.isBefore(
              DateTime(_start.year, _start.month, _start.day),
            ) &&
            item.date.isBefore(
              DateTime(
                _end.year,
                _end.month,
                _end.day,
              ).add(const Duration(days: 1)),
            ),
      )
      .toList();

  double _sum(TransactionKind kind) => _period
      .where((item) => item.kind == kind)
      .fold(0, (sum, item) => sum + item.amount);

  Future<void> _pickDate({required bool start}) async {
    final value = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (value == null) return;
    setState(() {
      if (start) {
        _start = value;
        if (_start.isAfter(_end)) _end = value;
      } else {
        _end = value;
        if (_end.isBefore(_start)) _start = value;
      }
    });
  }

  Future<Uint8List> _createPdf() async {
    final income = _sum(TransactionKind.income),
        expenses = _sum(TransactionKind.expense);
    final byBus = <String, List<FinancialTransaction>>{};
    for (final item in _period) {
      byBus.putIfAbsent(item.busId, () => []).add(item);
    }
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Header(
            level: 0,
            child: pw.Text('Smart Manager — Financial report'),
          ),
          pw.Text(
            'Period: ${DateFormat('d MMM yyyy').format(_start)} – ${DateFormat('d MMM yyyy').format(_end)}',
          ),
          pw.SizedBox(height: 18),
          pw.TableHelper.fromTextArray(
            headers: ['Summary', 'Amount (TZS)'],
            data: [
              ['Income', income.toStringAsFixed(0)],
              ['Expenses', expenses.toStringAsFixed(0)],
              ['Net', (income - expenses).toStringAsFixed(0)],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            context.tr('byBus'),
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(
            headers: ['Bus', 'Transactions', 'Income', 'Expenses'],
            data: byBus.entries.map((entry) {
              final busIncome = entry.value
                  .where((t) => t.kind == TransactionKind.income)
                  .fold<double>(0, (s, t) => s + t.amount);
              final busExpenses = entry.value
                  .where((t) => t.kind == TransactionKind.expense)
                  .fold<double>(0, (s, t) => s + t.amount);
              return [
                entry.key,
                '${entry.value.length}',
                busIncome.toStringAsFixed(0),
                busExpenses.toStringAsFixed(0),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Transactions',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Bus', 'Category', 'Type', 'Amount'],
            data: _period
                .map(
                  (t) => [
                    DateFormat('d MMM yyyy').format(t.date),
                    t.busId,
                    t.category,
                    t.kind.name,
                    t.amount.toStringAsFixed(0),
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  Future<void> _share() async {
    final bytes = await _createPdf();
    final fileName = _reportFileName;
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, name: fileName, mimeType: 'application/pdf'),
        ],
        fileNameOverrides: [fileName],
        subject: 'Smart Manager financial report',
        text:
            'Financial report: ${DateFormat('d MMM yyyy').format(_start)} – ${DateFormat('d MMM yyyy').format(_end)}',
      ),
    );
  }

  Future<void> _printReport() async {
    await Printing.layoutPdf(
      name: _reportFileName,
      onLayout: (_) => _createPdf(),
    );
  }

  String get _reportFileName =>
      'smart-manager-report-${DateFormat('yyyyMMdd').format(_start)}-${DateFormat('yyyyMMdd').format(_end)}.pdf';

  Future<void> _emailReport() async {
    final formKey = GlobalKey<FormState>();
    final recipient = TextEditingController();
    final subject = TextEditingController(
      text: 'Smart Manager financial report',
    );
    final message = TextEditingController(
      text:
          'Please find the financial report for ${DateFormat('d MMM yyyy').format(_start)} – ${DateFormat('d MMM yyyy').format(_end)} attached.',
    );
    final details = await showDialog<(String, String, String)?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Email report'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: recipient,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'To',
                    hintText: 'manager@example.com',
                  ),
                  validator: (value) =>
                      value == null ||
                          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(value.trim())
                      ? 'Enter a valid email address'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: subject,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter an email subject'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: message,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: 'Message'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('cancel')),
          ),
          FilledButton.icon(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, (
                  recipient.text.trim(),
                  subject.text.trim(),
                  message.text.trim(),
                ));
              }
            },
            icon: const Icon(Icons.send),
            label: const Text('Open email app'),
          ),
        ],
      ),
    );
    recipient.dispose();
    subject.dispose();
    message.dispose();
    if (details == null) return;
    try {
      final bytes = await _createPdf();
      if (Platform.isAndroid) {
        final temp = await getTemporaryDirectory();
        final file = File('${temp.path}/$_reportFileName');
        await file.writeAsBytes(bytes, flush: true);
        await _emailChannel.invokeMethod<void>('compose', {
          'recipient': details.$1,
          'subject': details.$2,
          'message': details.$3,
          'filePath': file.path,
          'fileName': _reportFileName,
        });
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                bytes,
                name: _reportFileName,
                mimeType: 'application/pdf',
              ),
            ],
            fileNameOverrides: [_reportFileName],
            subject: details.$2,
            text: 'To: ${details.$1}\n\n${details.$3}',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('reportEmailFailed'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'sw'
        ? 'sw_TZ'
        : 'en_TZ';
    final currency = NumberFormat.currency(
      locale: locale,
      symbol: 'TZS ',
      decimalDigits: 0,
    );
    final items = _period;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('reports')),
        actions: [
          IconButton(
            tooltip: context.tr('printPdfReport'),
            onPressed: items.isEmpty || _premium.isChecking
                ? null
                : () => _withQuota(_printReport),
            icon: const Icon(Icons.print_outlined),
          ),
          IconButton(
            tooltip: context.tr('emailPdfReport'),
            onPressed: items.isEmpty || _premium.isChecking
                ? null
                : () => _withQuota(_emailReport),
            icon: const Icon(Icons.email_outlined),
          ),
          IconButton(
            tooltip: context.tr('sharePdfReport'),
            onPressed: items.isEmpty || _premium.isChecking
                ? null
                : () => _withQuota(_share),
            icon: const Icon(Icons.ios_share),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(start: true),
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            DateFormat('d MMM yyyy', locale).format(_start),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text('to'),
                      ),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(start: false),
                          icon: const Icon(Icons.event),
                          label: Text(
                            DateFormat('d MMM yyyy', locale).format(_end),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _QuotaCard(
                    isPremium: _premium.isPremium,
                    checking: _premium.isChecking,
                    remaining: _premium.remainingReports,
                    onUpgrade: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PremiumScreen()),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _ReportValue(
                    title: context.tr('income'),
                    value: currency.format(_sum(TransactionKind.income)),
                    icon: Icons.trending_up,
                    color: Colors.green,
                  ),
                  _ReportValue(
                    title: context.tr('expenses'),
                    value: currency.format(_sum(TransactionKind.expense)),
                    icon: Icons.trending_down,
                    color: Colors.red,
                  ),
                  _ReportValue(
                    title: context.tr('netProfit'),
                    value: currency.format(
                      _sum(TransactionKind.income) -
                          _sum(TransactionKind.expense),
                    ),
                    icon: Icons.account_balance_wallet_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    context.tr('byBus'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(
                        child: Text(context.tr('noTransactionsPeriod')),
                      ),
                    )
                  else
                    ..._busSummaries(items, currency),
                  if (items.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () => _withQuota(_printReport),
                        icon: const Icon(Icons.print_outlined),
                        label: Text(context.tr('printPdfReport')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () => _withQuota(_share),
                        icon: const Icon(Icons.picture_as_pdf),
                        label: Text(context.tr('sharePdfReport')),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  List<Widget> _busSummaries(
    List<FinancialTransaction> items,
    NumberFormat currency,
  ) {
    final grouped = <String, List<FinancialTransaction>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.busId, () => []).add(item);
    }
    return grouped.entries.map((entry) {
      final income = entry.value
          .where((t) => t.kind == TransactionKind.income)
          .fold<double>(0, (s, t) => s + t.amount);
      final expense = entry.value
          .where((t) => t.kind == TransactionKind.expense)
          .fold<double>(0, (s, t) => s + t.amount);
      return Card(
        child: ListTile(
          leading: const Icon(Icons.directions_bus_outlined),
          title: Text(entry.key),
          subtitle: Text(
            '${entry.value.length} transactions · ${currency.format(income)} income · ${currency.format(expense)} expenses',
          ),
          trailing: Text(
            currency.format(income - expense),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );
    }).toList();
  }
}

class _QuotaCard extends StatelessWidget {
  const _QuotaCard({
    required this.isPremium,
    required this.checking,
    required this.remaining,
    required this.onUpgrade,
  });

  final bool isPremium;
  final bool checking;
  final int remaining;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isPremium
          ? Theme.of(context).colorScheme.primaryContainer
          : Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              isPremium ? Icons.diamond : Icons.receipt_long_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(isPremium ? 'premium' : 'premiumFree'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  if (checking)
                    const SizedBox(height: 16, child: LinearProgressIndicator())
                  else
                    Text(
                      isPremium
                          ? '${context.tr('unlimited')} · ${context.tr('premiumBenefitAds')}'
                          : '$remaining/${PremiumConfig.freeDailyReports} ${context.tr('reportsRemaining')}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (!isPremium && !checking)
              TextButton(
                onPressed: onUpgrade,
                child: Text(context.tr('goPremium')),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReportValue extends StatelessWidget {
  const _ReportValue({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String title, value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: .12),
        child: Icon(icon, color: color),
      ),
      title: Text(title),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
  );
}
