import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../expense.dart';
import '../store.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({
    super.key,
    required this.book,
    required this.category,
    required this.onClearCategory,
    required this.onOpen,
  });
  final Book book;
  final String? category;
  final VoidCallback onClearCategory;
  final ValueChanged<Expense> onOpen;

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final hits = widget.book.rows
        .where((r) => widget.category == null || r.category == widget.category)
        .where((r) => r.matches(query.trim().toLowerCase()))
        .toList();
    final months = <String, List<Expense>>{};
    for (final r in hits) {
      (months[r.date.substring(0, 7)] ??= []).add(r);
    }
    // One flat list of month headings and payments, so a long list stays quick to scroll.
    final lines = <Object>[
      for (final m in months.values) ...[m, ...m],
    ];
    return Column(
      children: [
        AppBar(title: const Text('Payments')),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search item, person, note',
            ),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        if (widget.category != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                label: Text('${widget.category}: ${money(total(hits))}'),
                onDeleted: widget.onClearCategory,
              ),
            ),
          ),
        Expanded(
          child: lines.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    widget.book.rows.isEmpty
                        ? 'No payments yet.'
                        : 'No payments match your search.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: lines.length,
                  itemBuilder: (_, i) => switch (lines[i]) {
                    final Expense e => PaymentRow(expense: e, onTap: () => widget.onOpen(e)),
                    final Object m => _MonthHeading(m as List<Expense>),
                  },
                ),
        ),
      ],
    );
  }
}

class _MonthHeading extends StatelessWidget {
  const _MonthHeading(this.rows);
  final List<Expense> rows;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.w600);
    return Container(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(width: 2, color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              DateFormat('MMMM yyyy').format(DateTime.parse(rows.first.date)),
              style: bold,
            ),
          ),
          Text(money(total(rows)), style: bold),
        ],
      ),
    );
  }
}

class PaymentRow extends StatelessWidget {
  const PaymentRow({super.key, required this.expense, required this.onTap});
  final Expense expense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = expense, theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(e.item.isEmpty ? e.category : e.item)),
                const SizedBox(width: 12),
                Text(money(e.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              [
                DateFormat('d MMM').format(DateTime.parse(e.date)),
                if (e.item.isNotEmpty) e.category,
                e.payee,
                e.method,
                e.note,
              ].where((s) => s.isNotEmpty).join(' · '),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
