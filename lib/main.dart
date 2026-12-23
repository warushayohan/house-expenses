import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'expense.dart';
import 'screens/backup.dart';
import 'screens/form.dart';
import 'screens/home.dart';
import 'screens/payments.dart';
import 'store.dart';

const yellow = Color(0xffffc91f), ink = Color(0xff191713);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final book = Book(await DbStore.open());
  await book.load();
  runApp(HouseApp(book: book));
}

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: yellow, brightness: b).copyWith(
    primary: dark ? yellow : ink,
    onPrimary: dark ? ink : Colors.white,
    surface: dark ? const Color(0xff161512) : Colors.white,
    onSurface: dark ? const Color(0xfff4f1e8) : ink,
    onSurfaceVariant: dark ? const Color(0xffb3ad9e) : const Color(0xff625d52),
    surfaceContainerHighest: dark ? const Color(0xff24221d) : const Color(0xfff0ede5),
    outlineVariant: dark ? const Color(0xff3a3730) : const Color(0xffdedad0),
  );
  final big = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontWeight: FontWeight.w700,
    color: scheme.onSurface,
    height: 1.1,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Barlow',
    scaffoldBackgroundColor: scheme.surface,
    textTheme: TextTheme(
      headlineSmall: big.copyWith(fontSize: 25),
      titleLarge: big.copyWith(fontSize: 26),
      bodyLarge: const TextStyle(fontSize: 16),
      bodyMedium: const TextStyle(fontSize: 16),
      bodySmall: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: yellow,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      titleTextStyle: big.copyWith(fontSize: 26, color: ink),
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: yellow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) =>
            IconThemeData(color: s.contains(WidgetState.selected) ? ink : scheme.onSurfaceVariant),
      ),
    ),
  );
}

class HouseApp extends StatelessWidget {
  const HouseApp({super.key, required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'House expenses',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: Shell(book: book),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.book});
  final Book book;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  String? category;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resumeDraft());
  }

  /// Reopens an expense that was being typed when Android closed the app.
  Future<void> _resumeDraft() async {
    final draft = await Draft.load();
    if (draft != null && mounted) await openForm(draft: draft);
  }

  Future<void> openForm({Expense? expense, Draft? draft}) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ExpenseForm(book: widget.book, expense: expense, draft: draft),
    ),
  );

  void show(int t, {String? only}) => setState(() {
    tab = t;
    category = only;
  });

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: tab == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) show(0);
    },
    child: Scaffold(
      body: ListenableBuilder(
        listenable: widget.book,
        builder: (context, _) => switch (tab) {
          1 => PaymentsScreen(
            book: widget.book,
            category: category,
            onClearCategory: () => show(1),
            onOpen: (e) => openForm(expense: e),
          ),
          3 => BackupScreen(book: widget.book),
          _ => HomeScreen(
            book: widget.book,
            onCategory: (c) => show(1, only: c),
            onOpen: (e) => openForm(expense: e),
          ),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => i == 2 ? openForm() : show(i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Payments'),
          NavigationDestination(icon: Icon(Icons.add_circle, size: 32), label: 'Add'),
          NavigationDestination(icon: Icon(Icons.save_alt), label: 'Backup'),
        ],
      ),
    ),
  );
}
