import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/financial_transaction.dart';

class LocalFinancialStore {
  static const _transactionKey = 'smart_manager_transactions';

  Future<List<FinancialTransaction>> getTransactions() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getStringList(_transactionKey) ?? [];
    return raw
        .map(
          (item) =>
              FinancialTransaction.fromJson(jsonDecode(item) as Map<String, dynamic>),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> save(FinancialTransaction transaction) async {
    final preferences = await SharedPreferences.getInstance();
    final transactions = await getTransactions();
    final index = transactions.indexWhere((item) => item.id == transaction.id);
    if (index >= 0) {
      transactions[index] = transaction;
    } else {
      transactions.add(transaction);
    }
    await preferences.setStringList(
      _transactionKey,
      transactions
          .map((item) => jsonEncode(item.toJson()))
          .toList(),
    );
  }

  Future<void> delete(String id) async {
    final preferences = await SharedPreferences.getInstance();
    final transactions = await getTransactions();
    transactions.removeWhere((item) => item.id == id);
    await preferences.setStringList(
      _transactionKey,
      transactions.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }
}
