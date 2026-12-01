import 'package:flutter/material.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/widgets/product_tile.dart';

enum StockFilter { all, low, out }

enum SortBy { az, za, lowestStock, highestPrice }

const _sortLabels = {
  SortBy.az: 'A to Z',
  SortBy.za: 'Z to A',
  SortBy.lowestStock: 'Lowest stock first',
  SortBy.highestPrice: 'Highest price first',
};

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String query = '';
  StockFilter filter = StockFilter.all;
  SortBy sort = SortBy.az;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final all = store.products;
        final lowCount = all.where((p) => p.low).length;
        final outCount = all.where((p) => p.stock <= 0).length;

        final list = all.where((p) {
          if (!p.name.toLowerCase().contains(query.toLowerCase())) return false;
          switch (filter) {
            case StockFilter.all:
              return true;
            case StockFilter.low:
              return p.low;
            case StockFilter.out:
              return p.stock <= 0;
          }
        }).toList();

        int byName(a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
        switch (sort) {
          case SortBy.az:
            list.sort(byName);
          case SortBy.za:
            list.sort((a, b) => byName(b, a));
          case SortBy.lowestStock:
            list.sort((a, b) => a.stock != b.stock ? a.stock.compareTo(b.stock) : byName(a, b));
          case SortBy.highestPrice:
            list.sort((a, b) => a.price != b.price ? b.price.compareTo(a.price) : byName(a, b));
        }

        final filtered = query.isNotEmpty || filter != StockFilter.all;

        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: SearchBar(
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(cs.surfaceContainerHigh),
              hintText: 'Search products',
              leading: const Icon(Icons.search),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          if (all.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 4),
              child: Row(children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _chip('All ${all.length}', StockFilter.all),
                      const SizedBox(width: 8),
                      _chip('Low stock $lowCount', StockFilter.low),
                      const SizedBox(width: 8),
                      _chip('Out of stock $outCount', StockFilter.out),
                    ]),
                  ),
                ),
                PopupMenuButton<SortBy>(
                  tooltip: 'Sort',
                  icon: const Icon(Icons.sort),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  onSelected: (v) => setState(() => sort = v),
                  itemBuilder: (_) => [
                    for (final s in SortBy.values)
                      CheckedPopupMenuItem(
                          value: s, checked: sort == s, child: Text(_sortLabels[s]!)),
                  ],
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    filtered
                        ? 'Showing ${list.length} of ${all.length}. Tap a product to sell.'
                        : 'Tap a product to sell. Sorted ${_sortLabels[sort]!.toLowerCase()}.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: cs.onSurfaceVariant)),
              ),
            ),
          ],
          Expanded(
            child: list.isEmpty
                ? _Empty(
                    filtered: filtered,
                    onClear: () => setState(() {
                      query = '';
                      filter = StockFilter.all;
                    }),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: list.length,
                    itemBuilder: (_, i) => ProductTile(product: list[i]),
                  ),
          ),
        ]);
      },
    );
  }

  Widget _chip(String label, StockFilter f) => ChoiceChip(
        label: Text(label),
        selected: filter == f,
        onSelected: (_) => setState(() => filter = f),
      );
}

class _Empty extends StatelessWidget {
  final bool filtered;
  final VoidCallback onClear;
  const _Empty({required this.filtered, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(filtered ? Icons.search_off : Icons.storefront_outlined,
              size: 64, color: cs.outline),
          const SizedBox(height: 12),
          Text(filtered ? 'No products match' : 'Your shelf is empty',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (filtered)
            TextButton(onPressed: onClear, child: const Text('Clear search and filters'))
          else
            Text('Tap "Add product" to add your first item.',
                textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}