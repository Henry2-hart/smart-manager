import 'package:flutter/material.dart';

import '../../core/data/local_financial_store.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/financial_transaction.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key, required this.kind});

  final TransactionKind kind;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final formKey = GlobalKey<FormState>();
  final amount = TextEditingController();
  final bus = TextEditingController(text: 'T 123 ABC');
  final description = TextEditingController();
  DateTime date = DateTime.now();
  TimeOfDay time = TimeOfDay.now();
  String category = 'Fare collection';
  String payment = 'Cash';
  bool _saving = false;

  static const incomeCategories = [
    'Fare collection',
    'Charter',
    'Other income',
  ];
  static const expenseCategories = [
    'Fuel',
    'Maintenance and repairs',
    'Parking fees',
    'Government fees and permits',
    'Staff allowances',
    'Cleaning',
    'Other expenses',
  ];
  static const paymentMethods = ['Cash', 'Mobile money', 'Bank', 'Card'];

  Future<void> save() async {
    if (_saving || !formKey.currentState!.validate()) return;
    final recordDate = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() => _saving = true);
    try {
      await LocalFinancialStore().save(
        FinancialTransaction(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          kind: widget.kind,
          amount: double.parse(amount.text.replaceAll(',', '').trim()),
          date: recordDate,
          category: category,
          busId: bus.text.trim(),
          paymentMethod: payment,
          description: description.text.trim(),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      debugPrint('Transaction could not be saved: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('transactionSaveFailed'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    amount.dispose();
    bus.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.kind == TransactionKind.income
        ? incomeCategories
        : expenseCategories;
    category = categories.contains(category) ? category : categories.first;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.kind == TransactionKind.income
              ? context.tr('recordIncomeTitle')
              : context.tr('recordExpenseTitle'),
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return context.tr('enterAmount');
                }
                final parsed = double.tryParse(
                  value.replaceAll(',', '').trim(),
                );
                if (parsed == null || parsed <= 0) {
                  return context.tr('enterValidAmount');
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: context.tr('amountTzs'),
                prefixIcon: const Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: category,
              items: categories
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(context.trCategory(item)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => category = value);
              },
              decoration: InputDecoration(
                labelText: context.tr('category'),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: bus,
              validator: (value) => value == null || value.trim().isEmpty
                  ? context.tr('enterBusRegistration')
                  : null,
              decoration: InputDecoration(
                labelText: context.tr('busRegistration'),
                prefixIcon: const Icon(Icons.directions_bus_outlined),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: payment,
              items: paymentMethods
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(context.trPayment(item)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => payment = value);
              },
              decoration: InputDecoration(
                labelText: context.tr('paymentMethod'),
                prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final value = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (value != null) setState(() => date = value);
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text('${date.day}/${date.month}/${date.year}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final value = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (value != null) setState(() => time = value);
                    },
                    icon: const Icon(Icons.schedule),
                    label: Text(time.format(context)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: description,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: context.tr('descriptionOptional'),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _saving ? null : save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(context.tr('saveTransaction')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
