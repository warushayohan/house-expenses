import 'dart:convert';
import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';

const categories = <String, Color>{
  'Land and legal': Color(0xff6b6558),
  'Plans and approvals': Color(0xff7a4fb5),
  'Labour': Color(0xff1769c2),
  'Cement, sand and metal': Color(0xff8d9399),
  'Bricks and blocks': Color(0xffc4472b),
  'Steel': Color(0xff2b4a63),
  'Roofing and timber': Color(0xff8a5a2b),
  'Doors and windows': Color(0xff18938c),
  'Electrical': Color(0xffe07a00),
  'Plumbing and bathroom': Color(0xff3fa3dc),
  'Tiles and flooring': Color(0xffc23a7c),
  'Paint and finishing': Color(0xff5b9b3a),
  'Transport and hire': Color(0xff474a8f),
  'Other': Color(0xffa39a86),
};

const methods = ['Cash', 'Bank transfer', 'Card', 'Cheque'];

String newId() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
    Random().nextInt(1 << 32).toRadixString(36);

/// The day as yyyy-MM-dd, which also sorts by date.
String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String money(double n) =>
    'LKR ${NumberFormat(n == n.roundToDouble() ? '#,##0' : '#,##0.00').format(n)}';

/// Reads "1,20,000", "Rs. 85000.50" or "LKR 500". Null if it is not a positive amount.
double? parseAmount(String s) {
  final t = s
      .replaceFirst(RegExp(r'^\s*(LKR|Rs\.?)\s*', caseSensitive: false), '')
      .replaceAll(RegExp(r'[,\s]'), '');
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(t)) return null;
  final n = double.parse(t);
  return n > 0 ? n : null;
}

/// Adds in cents, so the total has no rounding drift.
double total(Iterable<Expense> rows) =>
    rows.fold<int>(0, (t, r) => t + (r.amount * 100).round()) / 100;

class Expense {
  const Expense({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
    required this.created,
    this.item = '',
    this.payee = '',
    this.method = '',
    this.note = '',
  });

  final String id, item, category, date, payee, method, note;
  final double amount;
  final int created;

  factory Expense.fromJson(Map<String, dynamic> j) {
    String text(String k) => '${j[k] ?? ''}';
    final date = text('date');
    return Expense(
      id: text('id').isEmpty ? newId() : text('id'),
      amount: (j['amount'] as num).toDouble(),
      item: text('item'),
      category: categories.containsKey(j['category']) ? text('category') : 'Other',
      date: RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(date) && DateTime.tryParse(date) != null
          ? date
          : dayKey(DateTime.now()),
      payee: text('payee'),
      method: text('method'),
      note: text('note'),
      created: (j['created'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'item': item,
    'category': category,
    'date': date,
    'payee': payee,
    'method': method,
    'note': note,
    'created': created,
  };

  bool matches(String query) =>
      [item, payee, note, category, method].join(' ').toLowerCase().contains(query);
}

String toBackup(List<Expense> rows) =>
    jsonEncode({'app': 'house-expenses', 'version': 1, 'expenses': rows});

/// Throws a [FormatException] if the text is not a backup of this app.
List<Expense> fromBackup(String text) {
  try {
    final j = jsonDecode(text) as Map<String, dynamic>;
    if (j['app'] != 'house-expenses') throw const FormatException();
    return [for (final e in j['expenses'] as List) Expense.fromJson(e as Map<String, dynamic>)]
        .where((e) => e.amount.isFinite && e.amount > 0)
        .toList();
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('Not a House expenses backup');
  }
}

String toCsv(List<Expense> newestFirst) {
  // A leading quote stops Excel from running text such as "=1+1" as a formula.
  String cell(Object v) {
    var s = '$v';
    if (v is String && RegExp(r'^[=+\-@\t]').hasMatch(s)) s = "'$s";
    return '"${s.replaceAll('"', '""')}"';
  }

  final rows = <List<Object>>[
    ['Date', 'Item', 'Category', 'Amount (LKR)', 'Paid to', 'Paid by', 'Note'],
    for (final r in newestFirst.reversed)
      [r.date, r.item, r.category, r.amount, r.payee, r.method, r.note],
  ];
  return '\ufeff${rows.map((r) => r.map(cell).join(',')).join('\r\n')}';
}
