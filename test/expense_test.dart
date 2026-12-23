import 'package:flutter_test/flutter_test.dart';
import 'package:house_expenses/expense.dart';
import 'package:house_expenses/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Expense make(String id, double amount, {String item = ''}) =>
    Expense(id: id, amount: amount, category: 'Steel', date: '2026-12-01', created: 1, item: item);

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('reads amounts as people type them', () {
    expect(parseAmount('1,20,000'), 120000);
    expect(parseAmount('Rs. 85000.50'), 85000.5);
    expect(parseAmount('LKR 500'), 500);
    for (final bad in ['', '0', '-5', 'abc', '1.234']) {
      expect(parseAmount(bad), isNull, reason: bad);
    }
  });

  test('totals have no rounding drift', () {
    expect(total([make('a', .1), make('b', .2)]), .3);
    expect(money(245000.5), 'LKR 245,000.50');
    expect(money(40000), 'LKR 40,000');
  });

  test('a backup comes back the same, and other files are refused', () {
    final back = fromBackup(toBackup([make('a', 1500.75, item: 'සිමෙන්ති')]));
    expect(back.single.toJson(), make('a', 1500.75, item: 'සිමෙන්ති').toJson());
    for (final bad in ['', '[]', '{"app":"other"}', '{"app":"house-expenses"}']) {
      expect(() => fromBackup(bad), throwsFormatException, reason: bad);
    }
  });

  test('CSV text cannot run as a formula', () {
    expect(toCsv([make('a', 1, item: '=1+1 "x"')]), contains('"\'=1+1 ""x"""'));
  });

  test('saves, replaces and deletes', () async {
    final book = Book(await DbStore.open(inMemoryDatabasePath));
    await book.save([make('a', 1), make('b', 2)]);
    await book.save([make('b', 5)]);
    expect(total(book.rows), 6);
    await book.delete(book.rows.firstWhere((r) => r.id == 'b'));
    expect(book.rows.single.id, 'a');
  });

  test('opens the database of version 1.0', () async {
    final db = await openDatabase(inMemoryDatabasePath, singleInstance: false);
    await db.execute('CREATE TABLE expenses (id TEXT PRIMARY KEY, body TEXT NOT NULL)');
    await db.insert('expenses', {
      'id': 'm1',
      'body':
          '{"id":"m1","amount":120000,"item":"Cement","category":"Cement, sand and metal",'
          '"date":"2026-12-23","payee":"","method":"Cash","note":"","created":1798000000000}',
    });
    expect((await DbStore(db).all()).single.amount, 120000);
  });
}
