import 'package:flutter/material.dart';

enum TransactionKind { income, expense }

class FinancialTransaction {
  FinancialTransaction({
    required this.id,
    required this.kind,
    required this.amount,
    required this.date,
    required this.category,
    required this.busId,
    this.paymentMethod = 'Cash',
    this.description = '',
  });

  final String id;
  final TransactionKind kind;
  final double amount;
  final DateTime date;
  final String category;
  final String busId;
  final String paymentMethod;
  final String description;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'amount': amount,
        'date': date.toIso8601String(),
        'category': category,
        'busId': busId,
        'paymentMethod': paymentMethod,
        'description': description,
      };

  factory FinancialTransaction.fromJson(Map<String, dynamic> json) {
    return FinancialTransaction(
      id: json['id'] as String,
      kind: json['kind'] == 'income'
          ? TransactionKind.income
          : TransactionKind.expense,
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      category: json['category'] as String,
      busId: json['busId'] as String,
      paymentMethod: json['paymentMethod'] as String? ?? 'Cash',
      description: json['description'] as String? ?? '',
    );
  }

  IconData get icon =>
      kind == TransactionKind.income ? Icons.trending_up : Icons.trending_down;

  Color get color =>
      kind == TransactionKind.income ? AppColors.income : AppColors.expense;
}

class AppColors {
  static const income = Color(0xFF0F8A5F);
  static const expense = Color(0xFFEF5A67);
}
