import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../expense.dart';
import '../store.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.book});
  final Book book;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  static const _key = 'last_backup';
  String? last;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => last = p.getString(_key));
    });
  }

  void say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> write(String ending, String mime, String text) async {
    try {
      final saved = await FilePicker.saveFile(
        fileName: 'house-expenses-${dayKey(DateTime.now())}.$ending',
        bytes: utf8.encode(text),
        mimeType: mime,
      );
      if (saved != null) say('File saved');
      return saved != null;
    } catch (_) {
      say('The file could not be saved.');
      return false;
    }
  }

  Future<void> backup() async {
    if (!await write('json', 'application/json', toBackup(widget.book.rows))) return;
    final today = dayKey(DateTime.now());
    await (await SharedPreferences.getInstance()).setString(_key, today);
    if (mounted) setState(() => last = today);
  }

  Future<void> restore() async {
    final List<Expense> found;
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final have = {for (final r in widget.book.rows) r.id};
      found = fromBackup(utf8.decode(await file.readAsBytes()))
          .where((e) => !have.contains(e.id))
          .toList();
    } catch (_) {
      return say('That is not a House expenses backup.');
    }
    if (found.isEmpty) return say('Everything in that backup is already here.');
    if (!mounted) return;
    final n = '${found.length} payment${found.length == 1 ? '' : 's'}';
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add $n?'),
        content: Text('They come to ${money(total(found))}. Payments already here stay.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await widget.book.save(found);
      say('Added $n');
    } catch (_) {
      say('Not restored. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final empty = widget.book.rows.isEmpty;
    return Column(
      children: [
        AppBar(title: const Text('Backup')),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Your expenses are stored on this phone. Save a backup often, and keep it in '
                'Google Drive or send it to yourself.',
              ),
              _Section(
                title: 'Save a backup',
                text: last == null
                    ? 'No backup saved yet.'
                    : 'Last backup: ${DateFormat('d MMMM yyyy').format(DateTime.parse(last!))}.',
                button: 'Save backup file',
                onPressed: empty ? null : backup,
              ),
              _Section(
                title: 'Restore',
                text: 'Adds the payments from a backup file. Payments already here stay.',
                button: 'Choose backup file',
                onPressed: restore,
              ),
              _Section(
                title: 'Excel',
                text: 'Saves every payment as a CSV file that opens in Excel.',
                button: 'Save CSV file',
                onPressed: empty ? null : () => write('csv', 'text/csv', toCsv(widget.book.rows)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.text,
    required this.button,
    required this.onPressed,
  });
  final String title, text, button;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(text),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
          child: Text(button),
        ),
      ],
    ),
  );
}
