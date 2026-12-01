import 'package:flutter/material.dart';
import 'package:tindatrack/models/product.dart';
import 'package:tindatrack/services/image_service.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

void productDialog(BuildContext context, [Product? p]) {
  final name = TextEditingController(text: p?.name ?? '');
  final price = TextEditingController(text: p == null ? '' : _num(p.price));
  final stock = TextEditingController(text: p?.stock.toString() ?? '');
  final min = TextEditingController(text: (p?.minStock ?? settings.defaultMin).toString());
  String? imageUrl = p?.imageUrl;
  bool uploading = false;
  String? imgError;

  showDialog(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setS) {
        final cs = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Text(p == null ? 'New product' : 'Edit product'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 8),
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 72,
                  height: 72,
                  color: cs.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: uploading
                      ? const SizedBox(
                          width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : imageUrl != null
                          ? Image.network(imageUrl!,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined))
                          : Icon(Icons.image_outlined, size: 30, color: cs.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  OutlinedButton.icon(
                    onPressed: uploading
                        ? null
                        : () async {
                            if (!ImageService.configured) {
                              setS(() => imgError =
                                  'Photos are not set up yet. Add your Cloudinary details in lib/config/cloudinary_config.dart.');
                              return;
                            }
                            setS(() {
                              uploading = true;
                              imgError = null;
                            });
                            try {
                              final url = await ImageService.pickAndUpload();
                              if (url != null) imageUrl = url;
                            } catch (_) {
                              imgError = 'Could not upload the photo. Check your internet and try again.';
                            }
                            setS(() => uploading = false);
                          },
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(imageUrl == null ? 'Add photo' : 'Change photo'),
                  ),
                  if (imageUrl != null && !uploading)
                    TextButton(
                        onPressed: () => setS(() => imageUrl = null),
                        child: const Text('Remove photo')),
                  if (imgError != null)
                    Text(imgError!, style: TextStyle(fontSize: 11.5, color: cs.error)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
                controller: name,
                autofocus: p == null,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Name', prefixIcon: Icon(Icons.sell_outlined))),
            const SizedBox(height: 12),
            TextField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Price', prefixText: '${settings.currency} ')),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: stock,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stock'))),
              const SizedBox(width: 12),
              Expanded(
                  child: TextField(
                      controller: min,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Low at'))),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: uploading
                  ? null
                  : () {
                      final n = name.text.trim();
                      final pr = double.tryParse(price.text);
                      final st = int.tryParse(stock.text);
                      final mn = int.tryParse(min.text) ?? settings.defaultMin;
                      if (n.isEmpty || pr == null || st == null) return;
                      if (p == null) {
                        store.addProduct(Product(
                            id: DateTime.now().microsecondsSinceEpoch.toString(),
                            name: n,
                            price: pr,
                            stock: st,
                            minStock: mn,
                            imageUrl: imageUrl));
                      } else {
                        p.name = n;
                        p.price = pr;
                        p.stock = st;
                        p.minStock = mn;
                        p.imageUrl = imageUrl;
                        store.update(p);
                      }
                      Navigator.pop(ctx);
                    },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
}

void restockDialog(BuildContext context, Product p) {
  final c = TextEditingController();
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      icon: const Icon(Icons.add_box_outlined),
      title: Text('Restock ${p.name}'),
      content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
              labelText: 'Quantity to add', helperText: '${p.stock} in stock now')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final q = int.tryParse(c.text);
            if (q == null || q <= 0) return;
            p.stock += q;
            store.update(p);
            Navigator.pop(context);
          },
          child: const Text('Add stock'),
        ),
      ],
    ),
  );
}

void sellDialog(BuildContext context, Product p) {
  if (p.stock <= 0) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${p.name} is out of stock')));
    return;
  }
  int qty = 1;
  showDialog(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setS) {
        final cs = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Text(p.name),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${peso(p.price)} each', style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.filledTonal(
                  iconSize: 28,
                  onPressed: qty > 1 ? () => setS(() => qty--) : null,
                  icon: const Icon(Icons.remove)),
              SizedBox(
                  width: 90,
                  child: Text('$qty',
                      textAlign: TextAlign.center,
                      style: Theme.of(ctx)
                          .textTheme
                          .displaySmall
                          ?.copyWith(fontWeight: FontWeight.w800))),
              IconButton.filledTonal(
                  iconSize: 28,
                  onPressed: qty < p.stock ? () => setS(() => qty++) : null,
                  icon: const Icon(Icons.add)),
            ]),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                  color: cs.primaryContainer, borderRadius: BorderRadius.circular(14)),
              child: Column(children: [
                Text('Total', style: TextStyle(color: cs.onPrimaryContainer)),
                Text(peso(p.price * qty),
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: cs.onPrimaryContainer)),
              ]),
            ),
            const SizedBox(height: 8),
            Text('${p.stock} in stock', style: Theme.of(ctx).textTheme.bodySmall),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                store.sell(p, qty);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('Sold $qty × ${p.name}')));
              },
              child: const Text('Confirm sale'),
            ),
          ],
        );
      },
    ),
  );
}