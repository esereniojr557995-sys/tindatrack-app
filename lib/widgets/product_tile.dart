import 'package:flutter/material.dart';
import 'package:tindatrack/models/product.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';
import 'package:tindatrack/widgets/dialogs.dart';

/// Each product gets its own soft color, based on its name.
(Color, Color) _avatarColors(BuildContext context, String name) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  const hues = [152.0, 172.0, 200.0, 38.0, 14.0, 268.0, 330.0];
  final hue = hues[name.codeUnits.fold<int>(0, (a, c) => a + c) % hues.length];
  final bg = HSLColor.fromAHSL(1, hue, dark ? 0.35 : 0.55, dark ? 0.28 : 0.88).toColor();
  final fg = HSLColor.fromAHSL(1, hue, 0.6, dark ? 0.82 : 0.28).toColor();
  return (bg, fg);
}

class ProductTile extends StatelessWidget {
  final Product product;
  const ProductTile({super.key, required this.product});

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${product.name}?'),
        content: const Text('This removes it from your inventory. Past sales stay in your records.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final removed = product;
    store.deleteProduct(removed,
        onError: (m) => messenger
            .showSnackBar(SnackBar(content: Text('Could not delete ${removed.name}. $m'))));
    messenger.showSnackBar(SnackBar(
    content: Text('${removed.name} deleted'),
    duration: const Duration(seconds: 5),
    persist: false,
    action: SnackBarAction(label: 'Undo', onPressed: () => store.addProduct(removed)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = product;
    final accent = p.low ? cs.error : cs.primary;
    final (avBg, avFg) = _avatarColors(context, p.name);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: p.low
                ? cs.error.withValues(alpha: 0.4)
                : cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => sellDialog(context, p),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.low ? cs.errorContainer : avBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: p.imageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(p.imageUrl!,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.image_not_supported_outlined)),
                      )
                    : Text(
                        p.name.isEmpty ? '?' : p.name[0].toUpperCase(),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: p.low ? cs.onErrorContainer : avFg,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(peso(p.price),
                      style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${p.stock}',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: accent)),
                Text(p.low ? 'low stock' : 'in stock',
                    style: TextStyle(fontSize: 11, color: p.low ? cs.error : cs.onSurfaceVariant)),
              ]),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onSelected: (v) {
                  if (v == 'edit') productDialog(context, p);
                  if (v == 'stockin') stockInDialog(context, p);
                  if (v == 'delete') _confirmDelete(context);
                },
                itemBuilder: (_) => [
                  _item('stockin', Icons.move_to_inbox_outlined, 'Stock in'),
                  _item('edit', Icons.edit_outlined, 'Edit'),
                  _item('delete', Icons.delete_outline, 'Delete', color: cs.error),
                ],
              ),
            ]),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _item(String v, IconData icon, String label, {Color? color}) =>
      PopupMenuItem(
        value: v,
        child: Row(children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: color)),
        ]),
      );
}