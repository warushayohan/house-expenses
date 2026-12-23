import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'expense.dart';

abstract class Store {
  Future<List<Expense>> all();

  /// Saves every expense, or none of them if one fails.
  Future<void> putAll(List<Expense> rows);
  Future<void> delete(String id);
}

/// The file name and table are those of version 1.0 of the app, so an update keeps its data.
class DbStore implements Store {
  DbStore(this._db);
  final Database _db;

  static Future<DbStore> open([String path = 'expenses.db']) async => DbStore(
    await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) =>
          db.execute('CREATE TABLE expenses (id TEXT PRIMARY KEY, body TEXT NOT NULL)'),
    ),
  );

  @override
  Future<List<Expense>> all() async => [
    for (final r in await _db.query('expenses'))
      Expense.fromJson(jsonDecode(r['body'] as String) as Map<String, dynamic>),
  ];

  @override
  Future<void> putAll(List<Expense> rows) => _db.transaction((t) async {
    for (final r in rows) {
      await t.insert('expenses', {
        'id': r.id,
        'body': jsonEncode(r),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  });

  @override
  Future<void> delete(String id) => _db.delete('expenses', where: 'id = ?', whereArgs: [id]);
}

/// The expenses on screen, newest first.
class Book extends ChangeNotifier {
  Book(this._store);
  final Store _store;
  List<Expense> rows = const [];

  Future<void> load() async {
    rows = await _store.all()
      ..sort((a, b) {
        final byDay = b.date.compareTo(a.date);
        return byDay != 0 ? byDay : b.created.compareTo(a.created);
      });
    notifyListeners();
  }

  Future<void> save(List<Expense> changed) async {
    await _store.putAll(changed);
    await load();
  }

  Future<void> delete(Expense e) async {
    await _store.delete(e.id);
    await load();
  }

  /// Categories with spending, the largest first.
  List<MapEntry<String, double>> get byCategory =>
      [for (final c in categories.keys) MapEntry(c, total(rows.where((r) => r.category == c)))]
          .where((e) => e.value > 0)
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));
}
