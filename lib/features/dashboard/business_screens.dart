import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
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
import '../../core/widgets/error_state.dart';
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
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final buses = prefs.getStringList(_key) ?? [];
      final transactions = await _store.getTransactions();
      final totals = <String, double>{};
      for (final item in transactions) {
        totals.update(
          item.busId,
          (value) =>
              value +
              (item.kind == TransactionKind.income
                  ? item.amount
                  : -item.amount),
          ifAbsent: () =>
              item.kind == TransactionKind.income ? item.amount : -item.amount,
        );
      }
      if (!mounted) return;
      setState(() {
        _buses = buses..sort();
        _totals = totals;
        _loading = false;
        _loadFailed = false;
      });
    } catch (error) {
      debugPrint('Fleet data could not be loaded: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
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
    try {
      final prefs = await SharedPreferences.getInstance();
      final updated = prefs.getStringList(_key) ?? [];
      if (!updated.any(
        (bus) => bus.toLowerCase() == registration.toLowerCase(),
      )) {
        updated.add(registration);
      }
      final saved = await prefs.setStringList(_key, updated);
      if (!saved) throw StateError('Fleet changes were not saved.');
    } catch (error) {
      debugPrint('Fleet changes could not be saved: $error');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('busUpdateFailed'))));
      }
      return;
    }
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
    try {
      final prefs = await SharedPreferences.getInstance();
      final buses = prefs.getStringList(_key) ?? []
        ..remove(bus);
      final saved = await prefs.setStringList(_key, buses);
      if (!saved) throw StateError('Fleet changes were not saved.');
    } catch (error) {
      debugPrint('Fleet changes could not be saved: $error');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('busUpdateFailed'))));
      }
      return;
    }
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
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadFailed
          ? ErrorState(
              message: context.tr('dataLoadFailed'),
              retryLabel: context.tr('tryAgain'),
              onRetry: () => _load(),
            )
          : _buses.isEmpty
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
  bool _loadFailed = false;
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
    try {
      final allowed = await _premium.consumeReportQuota();
      if (!allowed) {
        _showUpgradeDialog();
        return;
      }
      await action();
    } catch (error) {
      debugPrint('Report action failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('reportActionFailed'))),
        );
      }
    }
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
    if (mounted) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      final values = await _store.getTransactions();
      if (!mounted) return;
      setState(() {
        _transactions = values;
        _loading = false;
        _loadFailed = false;
      });
    } catch (error) {
      debugPrint('Report data could not be loaded: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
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
    final net = income - expenses;
    final locale = Localizations.localeOf(context).languageCode == 'sw'
        ? 'sw_TZ'
        : 'en_TZ';
    final currency = NumberFormat.currency(
      locale: locale,
      symbol: 'TZS ',
      decimalDigits: 0,
    );
    final byBus = <String, List<FinancialTransaction>>{};
    for (final item in _period) {
      byBus.putIfAbsent(item.busId, () => []).add(item);
    }
    final sortedTransactions = _period.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final periodLabel =
        '${DateFormat('d MMM yyyy', locale).format(_start)} to ${DateFormat('d MMM yyyy', locale).format(_end)}';
    const primary = PdfColor.fromInt(0xFF2463EB);
    const dark = PdfColor.fromInt(0xFF172033);
    const green = PdfColor.fromInt(0xFF0F8A5F);
    const red = PdfColor.fromInt(0xFFEF5A67);
    const muted = PdfColor.fromInt(0xFF667085);
    const border = PdfColor.fromInt(0xFFE4E7EC);
    const pale = PdfColor.fromInt(0xFFF8FAFC);

    pw.Widget metric(String title, String value, PdfColor accent) =>
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFFFFFFF),
            border: pw.Border.all(color: border),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 28,
                height: 3,
                margin: const pw.EdgeInsets.only(bottom: 8),
                decoration: pw.BoxDecoration(color: accent),
              ),
              pw.Text(title, style: pw.TextStyle(fontSize: 8, color: muted)),
              pw.SizedBox(height: 4),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: dark,
                ),
              ),
            ],
          ),
        );

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 40),
        header: (_) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: border)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Container(
                width: 7,
                height: 28,
                margin: const pw.EdgeInsets.only(right: 10),
                decoration: pw.BoxDecoration(
                  color: primary,
                  borderRadius: pw.BorderRadius.circular(2),
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'SMART MANAGER',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: dark,
                        letterSpacing: 0.8,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Financial report',
                      style: pw.TextStyle(fontSize: 9, color: muted),
                    ),
                  ],
                ),
              ),
              pw.Text(
                periodLabel,
                style: pw.TextStyle(fontSize: 8, color: muted),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 10),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border)),
          ),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: muted),
          ),
        ),
        build: (_) => [
          pw.SizedBox(height: 10),
          pw.Text(
            'Report overview',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: dark,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            '$periodLabel\n${_period.length} transactions',
            style: pw.TextStyle(fontSize: 9, color: muted),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              pw.Expanded(
                child: metric('INCOME', currency.format(income), green),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: metric('EXPENSES', currency.format(expenses), red),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: metric('NET PROFIT', currency.format(net), primary),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            context.tr('byBus'),
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: dark,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: border, width: 0.5),
            headerDecoration: pw.BoxDecoration(color: pale),
            headerHeight: 28,
            cellHeight: 26,
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.center,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            headerStyle: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: dark,
            ),
            cellStyle: pw.TextStyle(fontSize: 8, color: dark),
            headers: ['Bus', 'Transactions', 'Income', 'Expenses', 'Net'],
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
                currency.format(busIncome),
                currency.format(busExpenses),
                currency.format(busIncome - busExpenses),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Transactions',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: dark,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: border, width: 0.5),
            headerDecoration: pw.BoxDecoration(color: pale),
            headerHeight: 28,
            cellHeight: 24,
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.center,
              4: pw.Alignment.centerRight,
            },
            headerStyle: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: dark,
            ),
            cellStyle: pw.TextStyle(fontSize: 8, color: dark),
            headers: ['Date', 'Bus', 'Category', 'Type', 'Amount'],
            data: sortedTransactions
                .map(
                  (t) => [
                    DateFormat('d MMM yyyy', locale).format(t.date),
                    t.busId,
                    t.category,
                    t.kind == TransactionKind.income ? 'Income' : 'Expense',
                    currency.format(t.amount),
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
            'Financial report: ${DateFormat('d MMM yyyy').format(_start)} to ${DateFormat('d MMM yyyy').format(_end)}',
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
          'Please find the financial report for ${DateFormat('d MMM yyyy').format(_start)} to ${DateFormat('d MMM yyyy').format(_end)} attached.',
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
          : _loadFailed
          ? ErrorState(
              message: context.tr('dataLoadFailed'),
              retryLabel: context.tr('tryAgain'),
              onRetry: () => _load(),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'REPORT PERIOD',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _DateButton(
                                  label: 'From',
                                  value: DateFormat(
                                    'd MMM yyyy',
                                    locale,
                                  ).format(_start),
                                  onTap: () => _pickDate(start: true),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Icon(
                                  Icons.arrow_forward,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                              ),
                              Expanded(
                                child: _DateButton(
                                  label: 'To',
                                  value: DateFormat(
                                    'd MMM yyyy',
                                    locale,
                                  ).format(_end),
                                  onTap: () => _pickDate(start: false),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _QuotaCard(
                    isPremium: _premium.isPremium,
                    checking: _premium.isChecking,
                    remaining: _premium.remainingReports,
                    onUpgrade: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PremiumScreen()),
                    ),
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: cardWidth,
                            child: _ReportValue(
                              title: context.tr('income'),
                              value: currency.format(
                                _sum(TransactionKind.income),
                              ),
                              icon: Icons.trending_up,
                              color: Colors.green,
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ReportValue(
                              title: context.tr('expenses'),
                              value: currency.format(
                                _sum(TransactionKind.expense),
                              ),
                              icon: Icons.trending_down,
                              color: Colors.red,
                            ),
                          ),
                          SizedBox(
                            width: constraints.maxWidth,
                            child: _ReportValue(
                              title: context.tr('netProfit'),
                              value: currency.format(
                                _sum(TransactionKind.income) -
                                    _sum(TransactionKind.expense),
                              ),
                              icon: Icons.account_balance_wallet_outlined,
                              color: Theme.of(context).colorScheme.primary,
                              emphasized: true,
                            ),
                          ),
                        ],
                      );
                    },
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
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.directions_bus_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.value.length} transactions',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          currency.format(income - expense),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Net',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _BusAmount(
                        label: 'Income',
                        value: currency.format(income),
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BusAmount(
                        label: 'Expenses',
                        value: currency.format(expense),
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _BusAmount extends StatelessWidget {
  const _BusAmount({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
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
                          ? '${context.tr('unlimited')} ${context.tr('premiumBenefitAds')}'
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
    this.emphasized = false,
  });
  final String title, value;
  final IconData icon;
  final Color color;
  final bool emphasized;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: emphasized
            ? Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(icon, size: 20, color: color),
                  ),
                  const SizedBox(height: 10),
                  Text(title, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: color,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
