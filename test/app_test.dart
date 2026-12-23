import 'package:flutter_test/flutter_test.dart';
import 'package:house_expenses/expense.dart';
import 'package:house_expenses/main.dart';
import 'package:house_expenses/store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryStore implements Store {
  final rows = <String, Expense>{};
  @override
  Future<List<Expense>> all() async => rows.values.toList();
  @override
  Future<void> putAll(List<Expense> r) async => rows.addAll({for (final e in r) e.id: e});
  @override
  Future<void> delete(String id) async => rows.remove(id);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Book> start(WidgetTester t) async {
    t.view
      ..physicalSize = const Size(1080, 2280)
      ..devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final book = Book(MemoryStore());
    await t.pumpWidget(HouseApp(book: book));
    await t.pumpAndSettle();
    return book;
  }

  Future<void> add(WidgetTester t, String amount, String category, String button) async {
    await t.enterText(find.byKey(const Key('amount')), amount);
    await t.tap(find.widgetWithText(ChoiceChip, category));
    await t.tap(find.text(button));
    await t.pumpAndSettle();
  }

  testWidgets('add, edit, delete and undo', (t) async {
    final book = await start(t);
    await t.tap(find.text('Add'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Enter the amount as a number, like 120000.'), findsOneWidget);
    await add(t, '1,20,000', 'Labour', 'Save, add another');
    await add(t, '40000', 'Steel', 'Save');
    expect(find.text('LKR 160,000'), findsOneWidget);
    expect(book.rows.every((r) => r.date == dayKey(DateTime.now())), isTrue);

    await t.tap(find.text('Payments'));
    await t.pumpAndSettle();
    await t.tap(find.text('LKR 40,000'));
    await t.pumpAndSettle();
    await add(t, '50000', 'Steel', 'Save');
    expect(total(book.rows), 170000);
    expect(book.rows, hasLength(2));

    await t.tap(find.text('LKR 50,000'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Delete'));
    await t.pumpAndSettle();
    expect(total(book.rows), 120000);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(total(book.rows), 170000);
  });

  testWidgets('a half-typed expense survives a restart', (t) async {
    await start(t);
    await t.tap(find.text('Add'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('item')), 'River sand');
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await start(t);
    expect(find.text('River sand'), findsOneWidget);
    await t.tap(find.byTooltip('Cancel'));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await start(t);
    expect(find.text('River sand'), findsNothing);
  });
}
