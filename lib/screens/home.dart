import 'package:material_ui/material_ui.dart';

import '../expense.dart';
import '../main.dart';
import '../store.dart';
import 'payments.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.book, required this.onCategory, required this.onOpen});
  final Book book;
  final ValueChanged<String> onCategory;
  final ValueChanged<Expense> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sum = total(book.rows), count = book.rows.length, parts = book.byCategory;
    return Column(
      children: [
        AppBar(title: const Text('House expenses'), primary: true),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                color: yellow,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              money(sum),
                              key: const Key('total'),
                              style: text.titleLarge!.copyWith(fontSize: 42, color: ink),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              count == 0
                                  ? 'Nothing added yet'
                                  : '$count payment${count == 1 ? '' : 's'} so far',
                              style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 240),
                          child: AspectRatio(
                            aspectRatio: 200 / 180,
                            child: CustomPaint(painter: HousePainter(parts, sum)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: count == 0
                      ? [
                          const Text(
                            'Tap Add to enter your first payment. The house fills up as you '
                            'spend, one colour for each category.',
                          ),
                        ]
                      : [
                          Text('Where the money went', style: text.headlineSmall),
                          const SizedBox(height: 6),
                          for (final p in parts)
                            _CategoryBar(
                              name: p.key,
                              amount: p.value,
                              share: p.value / sum,
                              onTap: () => onCategory(p.key),
                            ),
                          const SizedBox(height: 22),
                          Text('Latest payments', style: text.headlineSmall),
                          for (final e in book.rows.take(4))
                            PaymentRow(expense: e, onTap: () => onOpen(e)),
                        ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.name,
    required this.amount,
    required this.share,
    required this.onTap,
  });
  final String name;
  final double amount, share;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(name)),
              const SizedBox(width: 12),
              Text(money(amount), style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: share,
            minHeight: 10,
            color: categories[name],
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(2),
          ),
        ],
      ),
    ),
  );
}

/// A house whose walls are filled from the ground up, one band for each category.
class HousePainter extends CustomPainter {
  HousePainter(this.parts, this.sum);
  final List<MapEntry<String, double>> parts;
  final double sum;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 180);
    final house = Path()
      ..addPolygon(const [
        Offset(100, 14), Offset(186, 82), Offset(172, 82), Offset(172, 180), Offset(28, 180), //
        Offset(28, 82), Offset(14, 82), Offset(46, 57), Offset(46, 24), Offset(64, 24),
        Offset(64, 43),
      ], true);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = ink;

    canvas.save();
    canvas.clipPath(house);
    canvas.drawColor(const Color(0xfffff3c4), BlendMode.src);
    var y = 180.0;
    for (final p in parts) {
      final h = 166 * p.value / sum;
      y -= h;
      canvas.drawRect(Rect.fromLTWH(0, y, 200, h + .5), Paint()..color = categories[p.key]!);
    }
    final joint = Paint()..color = const Color(0x47191713);
    for (var row = 0; row * 8 < 180; row++) {
      final top = row * 8.0;
      canvas.drawLine(Offset(0, top), Offset(200, top), joint);
      for (var x = row.isEven ? 7.0 : 21.0; x < 200; x += 28) {
        canvas.drawLine(Offset(x, top), Offset(x, top + 8), joint);
      }
    }
    canvas.restore();

    for (final r in const [
      Rect.fromLTRB(88, 128, 114, 182),
      Rect.fromLTRB(46, 98, 70, 120),
      Rect.fromLTRB(130, 98, 154, 120),
    ]) {
      canvas.drawRect(r, Paint()..color = const Color(0xffffffff));
      canvas.drawRect(r, line..strokeWidth = 3);
    }
    canvas.drawLine(const Offset(58, 98), const Offset(58, 120), line..strokeWidth = 2);
    canvas.drawLine(const Offset(142, 98), const Offset(142, 120), line);
    canvas.drawCircle(const Offset(108, 155), 2, Paint()..color = ink);
    canvas.drawPath(house, line..strokeWidth = 4);
  }

  @override
  bool shouldRepaint(HousePainter old) => old.parts != parts;
}
