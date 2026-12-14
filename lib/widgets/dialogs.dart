import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tindatrack/models/product.dart';
import 'package:tindatrack/services/image_service.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

// ---------- validators: each returns a message, or null when the entry is fine ----------

String? _validateName(String? v, {String? exceptId}) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Enter the product name.';
  if (t.length > 40) return 'Name is too long (40 characters at most).';
  final taken = store.products.any(
      (x) => x.id != exceptId && x.name.trim().toLowerCase() == t.toLowerCase());
  if (taken) return 'A product named "$t" already exists.';
  return null;
}

String? _validatePrice(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Enter the price.';
  final n = double.tryParse(t);
  if (n == null || n.isNaN || n.isInfinite) return 'Price must be a number, like 18.50.';
  if (n < 0) return 'Price cannot be negative.';
  if (n == 0) return 'Price must be more than 0.';
  if (n > 1000000) return 'Price is too high (1,000,000 at most).';
  if (t.contains('.') && t.split('.').last.length > 2) return 'Use at most 2 decimal places.';
  return null;
}

String? _validateWhole(String? v, String label,
    {bool required = true, int min = 0, int max = 100000}) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return required ? 'Enter the ${label.toLowerCase()}.' : null;
  final n = int.tryParse(t);
  if (n == null) return '$label must be a whole number, like 10.';
  if (n < 0) return '$label cannot be negative.';
  if (n < min) return '$label must be at least $min.';
  if (n > max) return '$label is too large ($max at most).';
  return null;
}

// ---------- add / edit product (no stock here: use Stock in) ----------

void productDialog(BuildContext context, [Product? p]) {
  final messenger = ScaffoldMessenger.of(context);
  void showErr(String m) => messenger.showSnackBar(SnackBar(content: Text(m)));
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(text: p?.name ?? '');
  final price = TextEditingController(text: p == null ? '' : _num(p.price));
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
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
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
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5))
                        : imageUrl != null
                            ? Image.network(imageUrl!,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const Icon(Icons.broken_image_outlined))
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
                              } on SocketException {
                                imgError =
                                    'No internet connection. Check your connection and try again.';
                              } on TimeoutException {
                                imgError = 'The upload took too long. Please try again.';
                              } catch (_) {
                                imgError = 'Could not upload the photo. Please try again.';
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
              TextFormField(
                controller: name,
                autofocus: p == null,
                textCapitalization: TextCapitalization.words,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (v) => _validateName(v, exceptId: p?.id),
                decoration: const InputDecoration(
                    labelText: 'Name', prefixIcon: Icon(Icons.sell_outlined)),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: _validatePrice,
                decoration: InputDecoration(labelText: 'Price', prefixText: '${settings.currency} '),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: min,
                keyboardType: TextInputType.number,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (v) => _validateWhole(v, 'Low at', required: false),
                decoration: const InputDecoration(
                    labelText: 'Low at', helperText: 'Marked low when the stock reaches this number'),
              ),
              if (p == null) ...[
                const SizedBox(height: 10),
                Text('New products start with 0 stock. Use Stock in to add stock.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: uploading
                  ? null
                  : () {
                      // Show a message under every field that has a problem.
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final n = name.text.trim();
                      final pr = double.parse(price.text.trim());
                      final mnText = min.text.trim();
                      final mn = mnText.isEmpty ? settings.defaultMin : int.parse(mnText);
                      if (p == null) {
                        store.addProduct(
                            Product(
                                id: DateTime.now().microsecondsSinceEpoch.toString(),
                                name: n,
                                price: pr,
                                stock: 0,
                                minStock: mn,
                                imageUrl: imageUrl),
                            onError: showErr);
                        Navigator.pop(ctx);
                        messenger.showSnackBar(SnackBar(content: Text('$n added')));
                      } else {
                        final unchanged = n == p.name &&
                            pr == p.price &&
                            mn == p.minStock &&
                            imageUrl == p.imageUrl;
                        if (unchanged) {
                          Navigator.pop(ctx);
                          messenger.showSnackBar(
                              const SnackBar(content: Text('No changes to save')));
                          return;
                        }
                        p.name = n;
                        p.price = pr;
                        p.minStock = mn;
                        p.imageUrl = imageUrl;
                        store.update(p, onError: showErr);
                        Navigator.pop(ctx);
                        messenger.showSnackBar(SnackBar(content: Text('Changes to $n saved')));
                      }
                    },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
}

// ---------- stock in (adds stock and saves a log entry) ----------

void stockInDialog(BuildContext context, Product p) {
  final messenger = ScaffoldMessenger.of(context);
  void showErr(String m) => messenger.showSnackBar(SnackBar(content: Text(m)));
  final formKey = GlobalKey<FormState>();
  final qty = TextEditingController();
  final note = TextEditingController();
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.move_to_inbox_outlined),
      title: Text('Stock in: ${p.name}'),
      scrollable: true,
      content: Form(
        key: formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: qty,
            keyboardType: TextInputType.number,
            autofocus: true,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => _validateWhole(v, 'Quantity', min: 1, max: 100000),
            decoration: InputDecoration(
                labelText: 'Quantity to add', helperText: '${p.stock} in stock now'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: note,
            maxLength: 60,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                labelText: 'Note (optional)', hintText: 'e.g. delivery from supplier'),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            final q = int.parse(qty.text.trim());
            final newStock = p.stock + q;
            store.stockIn(p, q, note: note.text, onError: showErr);
            Navigator.pop(ctx);
            messenger.showSnackBar(
                SnackBar(content: Text('Stock in: $q × ${p.name}. Stock is now $newStock')));
          },
          child: const Text('Stock in'),
        ),
      ],
    ),
  );
}

// ---------- sell ----------

void sellDialog(BuildContext context, Product p) {
  final messenger = ScaffoldMessenger.of(context);
  if (p.stock <= 0) {
    messenger.showSnackBar(SnackBar(content: Text('${p.name} is out of stock. Use Stock in to add stock.')));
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
                store.sell(p, qty,
                    onError: (m) => messenger.showSnackBar(SnackBar(content: Text(m))));
                Navigator.pop(ctx);
                messenger.showSnackBar(SnackBar(content: Text('Sold $qty × ${p.name}')));
              },
              child: const Text('Confirm sale'),
            ),
          ],
        );
      },
    ),
  );
}