import 'package:flutter/material.dart';

/// Confirmation dialog for destructive actions.
/// Shows what will be deleted and what will stay, and can require typing a word.
Future<bool> showDangerDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String button,
  List<String> deletes = const [],
  List<String> keeps = const [],
  String? typeToConfirm,
}) async {
  final ctl = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;

      Widget group(String label, IconData icon, Color color, Color bg, List<String> items) =>
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: color)),
              const SizedBox(height: 6),
              for (final t in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(icon, size: 16, color: color)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(t, style: const TextStyle(fontSize: 13.5))),
                  ]),
                ),
            ]),
          );

      return StatefulBuilder(builder: (ctx, setS) {
        final ready =
            typeToConfirm == null || ctl.text.trim().toUpperCase() == typeToConfirm.toUpperCase();
        return AlertDialog(
          scrollable: true,
          icon: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: cs.errorContainer, shape: BoxShape.circle),
            child: Icon(Icons.delete_forever_outlined, color: cs.error, size: 30),
          ),
          title: Text(title, textAlign: TextAlign.center),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message,
                textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
            if (deletes.isNotEmpty) ...[
              const SizedBox(height: 16),
              group('WILL BE DELETED', Icons.close, cs.error,
                  cs.errorContainer.withValues(alpha: 0.5), deletes),
            ],
            if (keeps.isNotEmpty) ...[
              const SizedBox(height: 10),
              group('WILL STAY', Icons.check, cs.primary,
                  cs.primaryContainer.withValues(alpha: 0.5), keeps),
            ],
            if (typeToConfirm != null) ...[
              const SizedBox(height: 16),
              TextField(
                controller: ctl,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setS(() {}),
                decoration: InputDecoration(labelText: 'Type $typeToConfirm to confirm'),
              ),
            ],
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: cs.error, foregroundColor: cs.onError),
              onPressed: ready ? () => Navigator.pop(ctx, true) : null,
              child: Text(button),
            ),
          ],
        );
      });
    },
  );
  return ok == true;
}