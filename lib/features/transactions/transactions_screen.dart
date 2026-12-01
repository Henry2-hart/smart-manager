import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/data/local_financial_store.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/financial_transaction.dart';
import '../../core/widgets/error_state.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final store = LocalFinancialStore();
  List<FinancialTransaction> transactions = [];
  String search = '';
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (mounted && transactions.isEmpty) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      final values = await store.getTransactions();
      if (!mounted) return;
      setState(() {
        transactions = values;
        _loading = false;
        _loadFailed = false;
      });
    } catch (error) {
      debugPrint('Transactions could not be loaded: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode == 'sw'
        ? 'sw_TZ'
        : 'en_TZ';
    final currency = NumberFormat.currency(
      locale: locale,
      symbol: 'TZS ',
      decimalDigits: 0,
    );
    final filtered = transactions.where((item) {
      final query = search.toLowerCase();
      return item.category.toLowerCase().contains(query) ||
          item.busId.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('transactions'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) => setState(() => search = value),
              decoration: InputDecoration(
                hintText: context.tr('searchCategoryOrBus'),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _loadFailed
                  ? ErrorState(
                      message: context.tr('dataLoadFailed'),
                      retryLabel: context.tr('tryAgain'),
                      onRetry: () => load(),
                    )
                  : filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 150),
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 48,
                          color: colors.outline,
                        ),
                        const SizedBox(height: 12),
                        Center(child: Text(context.tr('noTransactionsFound'))),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: filtered.length,
                      itemBuilder: (_, index) {
                        final item = filtered[index];
                        return Dismissible(
                          key: ValueKey(item.id),
                          onDismissed: (_) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final failureMessage = context.tr(
                              'transactionDeleteFailed',
                            );
                            try {
                              await store.delete(item.id);
                              await load();
                            } catch (error) {
                              debugPrint(
                                'Transaction could not be deleted: $error',
                              );
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(content: Text(failureMessage)),
                              );
                              await load();
                            }
                          },
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) async =>
                              await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: Text(context.tr('deleteTransaction')),
                                  content: Text(
                                    context.tr('financialRecordRemoved'),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: Text(context.tr('cancel')),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: Text(context.tr('delete')),
                                    ),
                                  ],
                                ),
                              ) ??
                              false,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: colors.error,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colors.outlineVariant),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: item.color.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Icon(item.icon, color: item.color),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.trCategory(item.category),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${item.busId} · ${DateFormat('d MMM, HH:mm', locale).format(item.date)}',
                                        style: TextStyle(
                                          color: colors.onSurfaceVariant,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${item.kind == TransactionKind.income ? '+' : '-'}${currency.format(item.amount)}',
                                  style: TextStyle(
                                    color: item.color,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
