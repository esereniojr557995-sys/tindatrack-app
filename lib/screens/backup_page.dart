import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tindatrack/services/backup.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/utils/format.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  List<BackupInfo>? items;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final l = await Backup.list();
    if (mounted) setState(() => items = l);
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _shareFile() async {
    try {
      final result = await SharePlus.instance.share(ShareParams(
        title: 'Tindatrack backup',
        text: 'Tindatrack backup file',
        files: [XFile.fromData(Backup.fileBytes(), mimeType: 'application/json')],
        fileNameOverrides: [Backup.fileName()],
      ));
      if (result.status != ShareResultStatus.dismissed) {
        await settings.markBackedUp();
        if (mounted) setState(() {});
      }
    } catch (_) {
      _snack('Could not create the backup file');
    }
  }

  Future<void> _pickFile() async {
    try {
      final f = await FilePicker.pickFile();
      if (f == null) return;
      final data = Backup.parseFile(await f.readAsBytes());
      await _restore(data);
    } on FormatException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Could not read that file');
    }
  }

  Future<void> _restore(Map<String, dynamic> data) async {
    final t = DateTime.tryParse((data['time'] ?? '') as String);
    final pc = (data['products'] as List).length;
    final sc = (data['sales'] as List).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
            child: Icon(Icons.settings_backup_restore, color: cs.primary, size: 30),
          ),
          title: const Text('Restore this backup?', textAlign: TextAlign.center),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t == null ? 'Unknown date' : '${shortDate(t)}, ${timeText(t)}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('$pc products and $sc sales'),
              ]),
            ),
            const SizedBox(height: 12),
            Text(
                'This replaces your current products and sales. Your current data is saved as a backup first, so you can undo this.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore')),
          ],
        );
      },
    );
    if (ok != true) return;
    await Backup.apply(data);
    await _reload();
    _snack('Backup restored');
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all automatic backups?'),
        content: const Text(
            'Your current products and sales stay. Only the saved copies on this phone are removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Backup.deleteAll();
    await _reload();
  }

  Widget _mini(ColorScheme cs, IconData icon, String text) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: cs.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      ]);

  Widget _tile(BackupInfo b, ColorScheme cs) {
    final safety = b.reason != 'Daily backup';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: safety ? cs.tertiaryContainer : cs.primaryContainer,
              borderRadius: BorderRadius.circular(14)),
          child: Icon(safety ? Icons.shield_outlined : Icons.schedule,
              color: safety ? cs.onTertiaryContainer : cs.onPrimaryContainer),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${dayLabel(b.time)}, ${timeText(b.time)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(b.reason, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            const SizedBox(height: 6),
            Wrap(spacing: 12, runSpacing: 4, children: [
              _mini(cs, Icons.inventory_2_outlined, '${b.products} products'),
              _mini(cs, Icons.receipt_long_outlined, '${b.sales} sales'),
            ]),
          ]),
        ),
        const SizedBox(width: 8),
        FilledButton.tonal(onPressed: () => _restore(b.data), child: const Text('Restore')),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = Theme.of(context).textTheme;
    final list = items;

    final last = settings.lastBackup;
    final recent = last != null && DateTime.now().difference(last).inDays < 7;
    final days = last == null ? 0 : DateTime.now().difference(last).inDays;
    final statusText = last == null
        ? 'No backup file saved yet'
        : days == 0
            ? 'Backup file saved today'
            : 'Backup file saved $days day${days == 1 ? '' : 's'} ago';

    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: cs.primaryContainer, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(14)),
                child: Icon(Icons.save_alt, color: cs.onPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Backup file',
                    style: h.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800, color: cs.onPrimaryContainer)),
              ),
            ]),
            const SizedBox(height: 12),
            Text(
                'Save a file to Google Drive, Messenger or email. If you lose your phone, you can restore everything on a new one.',
                style: TextStyle(color: cs.onPrimaryContainer, height: 1.35)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                  color: cs.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(recent ? Icons.check_circle : Icons.info_outline,
                    size: 16, color: recent ? cs.primary : cs.error),
                const SizedBox(width: 6),
                Text(statusText, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                  onPressed: _shareFile,
                  icon: const Icon(Icons.ios_share),
                  label: const Text('Back up now')),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Restore from a file')),
            ),
          ]),
        ),
        const SizedBox(height: 28),
        Text('Automatic backups on this phone',
            style: h.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
            'Made once a day, and before clearing sales or restoring. They protect you from mistakes, but not from a lost phone. Use a backup file for that.',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.35)),
        const SizedBox(height: 12),
        if (list == null)
          const Padding(
              padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (list.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Icon(Icons.schedule, color: cs.outline),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('No automatic backups yet. One is made each day you open the app.',
                      style: TextStyle(color: cs.onSurfaceVariant))),
            ]),
          )
        else ...[
          for (final b in list) _tile(b, cs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _deleteAll,
              icon: Icon(Icons.delete_outline, color: cs.error),
              label: Text('Delete all automatic backups', style: TextStyle(color: cs.error)),
            ),
          ),
        ],
      ]),
    );
  }
}