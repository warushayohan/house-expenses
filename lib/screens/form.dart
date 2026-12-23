import 'dart:async';
import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../expense.dart';
import '../main.dart';
import '../store.dart';

/// An unfinished form, kept so that a phone call or a closed app loses nothing.
class Draft {
  Draft(this.editing, this.values);
  final Expense? editing;
  final Map<String, dynamic> values;

  static const _key = 'draft';

  static Future<Draft?> load() async {
    try {
      final s = (await SharedPreferences.getInstance()).getString(_key);
      if (s == null) return null;
      final j = jsonDecode(s) as Map<String, dynamic>;
      final e = j['editing'] as Map<String, dynamic>?;
      return Draft(e == null ? null : Expense.fromJson(e), j['values'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save() async => (await SharedPreferences.getInstance()).setString(
    _key,
    jsonEncode({'editing': editing, 'values': values}),
  );

  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);
}

class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key, required this.book, this.expense, this.draft});
  final Book book;
  final Expense? expense;
  final Draft? draft;

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  final amount = TextEditingController(), item = TextEditingController();
  final payee = TextEditingController(), note = TextEditingController();
  final amountFocus = FocusNode();
  late final Expense? old = widget.expense ?? widget.draft?.editing;
  String category = '', method = '';

  /// Null until chosen: the expense then gets the day on which it is saved.
  String? date;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final v = widget.draft?.values ?? old?.toJson() ?? const {};
    final a = v['amount'];
    amount.text = a is double ? (a == a.roundToDouble() ? '${a.toInt()}' : '$a') : '${a ?? ''}';
    item.text = '${v['item'] ?? ''}';
    payee.text = '${v['payee'] ?? ''}';
    note.text = '${v['note'] ?? ''}';
    category = '${v['category'] ?? ''}';
    method = '${v['method'] ?? ''}';
    date = v['date'] as String?;
    for (final c in [amount, item, payee, note]) {
      c.addListener(keep);
    }
  }

  @override
  void dispose() {
    for (final c in [amount, item, payee, note]) {
      c.dispose();
    }
    amountFocus.dispose();
    super.dispose();
  }

  void keep() => unawaited(
    Draft(old, {
      'amount': amount.text,
      'item': item.text,
      'payee': payee.text,
      'note': note.text,
      'category': category,
      'method': method,
      'date': date,
    }).save(),
  );

  void choose(VoidCallback change) {
    setState(change);
    keep();
  }

  Future<void> save({bool another = false}) async {
    if (busy) return;
    final n = parseAmount(amount.text);
    if (n == null || category.isEmpty) {
      setState(
        () =>
            error = n == null ? 'Enter the amount as a number, like 120000.' : 'Choose a category.',
      );
      if (n == null) amountFocus.requestFocus();
      return;
    }
    final messenger = ScaffoldMessenger.of(context), nav = Navigator.of(context);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.book.save([
        Expense(
          id: old?.id ?? newId(),
          amount: n,
          item: item.text.trim(),
          category: category,
          date: date ?? dayKey(DateTime.now()),
          payee: payee.text.trim(),
          method: method,
          note: note.text.trim(),
          created: old?.created ?? DateTime.now().millisecondsSinceEpoch,
        ),
      ]);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Not saved. Your phone may be out of storage.';
        });
      }
      return;
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('Saved ${money(n)}'), duration: const Duration(seconds: 2)),
      );
    if (!mounted) return;
    if (!another) return nav.pop();
    for (final c in [amount, item, payee, note]) {
      c.clear();
    }
    choose(() {
      busy = false;
      method = '';
    });
    amountFocus.requestFocus();
  }

  Future<void> delete() async {
    final e = old!;
    final messenger = ScaffoldMessenger.of(context), nav = Navigator.of(context);
    try {
      await widget.book.delete(e);
    } catch (_) {
      if (mounted) setState(() => error = 'Not deleted. Try again.');
      return;
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted ${money(e.amount)}'),
          persist: false,
          duration: const Duration(seconds: 8),
          action: SnackBarAction(label: 'Undo', onPressed: () => widget.book.save([e])),
        ),
      );
    nav.pop();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: date == null ? now : DateTime.parse(date!),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (d != null && mounted) choose(() => date = dayKey(d));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const label = TextStyle(fontWeight: FontWeight.w600);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(Draft.clear());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(old == null ? 'Add expense' : 'Edit expense'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Cancel',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          actions: [
            if (old != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Delete',
                onPressed: delete,
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              key: const Key('amount'),
              controller: amount,
              focusNode: amountFocus,
              autofocus: old == null,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 34),
              decoration: const InputDecoration(labelText: 'Amount (LKR)'),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('item'),
              controller: item,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What was it for?',
                hintText: 'Cement, 50 bags',
              ),
            ),
            const SizedBox(height: 16),
            const Text('Category', style: label),
            const SizedBox(height: 4),
            Wrap(
              spacing: 7,
              children: [
                for (final c in categories.entries)
                  ChoiceChip(
                    avatar: Icon(Icons.square_rounded, color: c.value, size: 16),
                    label: Text(c.key),
                    showCheckmark: false,
                    selected: category == c.key,
                    selectedColor: yellow,
                    labelStyle: TextStyle(color: category == c.key ? ink : scheme.onSurface),
                    onSelected: (_) => choose(() => category = c.key),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date',
                  suffixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(
                  date == null ? 'Today' : DateFormat('d MMMM yyyy').format(DateTime.parse(date!)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Paid by', style: label),
            const SizedBox(height: 4),
            Wrap(
              spacing: 7,
              children: [
                for (final m in methods)
                  ChoiceChip(
                    label: Text(m),
                    showCheckmark: false,
                    selected: method == m,
                    selectedColor: yellow,
                    labelStyle: TextStyle(color: method == m ? ink : scheme.onSurface),
                    onSelected: (on) => choose(() => method = on ? m : ''),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: payee,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Paid to', hintText: 'Shop or worker'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note or bill number'),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            // Keeps the buttons above the keyboard.
            padding: EdgeInsets.fromLTRB(16, 8, 16, 10 + MediaQuery.viewInsetsOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(error!, style: label.copyWith(color: scheme.error)),
                  ),
                Row(
                  children: [
                    if (old == null) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: busy ? null : () => save(another: true),
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                          child: const Text('Save, add another', textAlign: TextAlign.center),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: busy ? null : save,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          backgroundColor: yellow,
                          foregroundColor: ink,
                        ),
                        child: const Text('Save'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
