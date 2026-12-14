import 'package:flutter/material.dart';
import 'package:tindatrack/models/sale.dart';
import 'package:tindatrack/models/stock_in.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  final year = d.year != now.year ? ', ${d.year}' : '';
  return '${_days[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}$year';
}

String _clock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

class _Group {
  final String title;
  final String sub;
  final List<Object> rows;
  _Group(this.title, this.sub, this.rows);
}

List<_Group> _group<T>(List<T> items, DateTime Function(T) timeOf, String Function(List<T>) summary) {
  final sorted = [...items]..sort((a, b) => timeOf(b).compareTo(timeOf(a)));
  final map = <DateTime, List<T>>{};
  for (final x in sorted) {
    final t = timeOf(x);
    map.putIfAbsent(DateTime(t.year, t.month, t.day), () => []).add(x);
  }
   return [
    for (final e in map.entries)
      _Group(_dayLabel(e.key), summary(e.value), List<Object>.from(e.value as List))
  ];
}

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  int tab = 0; // 0 = stock in, 1 = sales

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final groups = tab == 0
            ? _group<StockIn>(store.stockIns, (x) => x.time,
                (l) => '${l.fold<int>(0, (a, x) => a + x.qty)} units in')
            : _group<Sale>(store.sales, (x) => x.time,
                (l) => '${peso(l.fold<double>(0, (a, x) => a + x.total))} · ${l.length} sales');
        final flat = <Object>[];
        for (final g in groups) {
          flat.add(g);
          flat.addAll(g.rows);
        }
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                      value: 0, label: Text('Stock in'), icon: Icon(Icons.move_to_inbox_outlined)),
                  ButtonSegment(
                      value: 1, label: Text('Sales'), icon: Icon(Icons.receipt_long_outlined)),
                ],
                selected: {tab},
                onSelectionChanged: (s) => setState(() => tab = s.first),
              ),
            ),
          ),
          Expanded(
            child: flat.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(tab == 0 ? Icons.move_to_inbox_outlined : Icons.receipt_long_outlined,
                            size: 64, color: cs.outline),
                        const SizedBox(height: 12),
                        Text(tab == 0 ? 'No stock-in logs yet' : 'No sales yet',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                            tab == 0
                                ? 'Use Stock in from a product menu to add stock.'
                                : 'Tap a product in Inventory to record a sale.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: cs.onSurfaceVariant)),
                      ]),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: flat.length,
                    itemBuilder: (_, i) {
                      final x = flat[i];
                      if (x is _Group) return _header(context, x);
                      if (x is StockIn) return _stockTile(context, x);
                      return _saleTile(context, x as Sale);
                    },
                  ),
          ),
        ]);
      },
    );
  }

  Widget _header(BuildContext context, _Group g) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
      child: Row(children: [
        Text(g.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const Spacer(),
        Text(g.sub, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
      ]),
    );
  }

  Widget _box(BuildContext context, {required IconData icon, required Widget body, required Widget trailing}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: cs.primaryContainer, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 22, color: cs.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(child: body),
        const SizedBox(width: 8),
        trailing,
      ]),
    );
  }

  Widget _stockTile(BuildContext context, StockIn s) {
    final cs = Theme.of(context).colorScheme;
    return _box(
      context,
      icon: Icons.move_to_inbox_outlined,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        Text('${s.before} → ${s.after} in stock · ${_clock(s.time)}',
            style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
        if (s.note.isNotEmpty)
          Text(s.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: cs.onSurfaceVariant)),
      ]),
      trailing: Text('+${s.qty}',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: cs.primary)),
    );
  }

  Widget _saleTile(BuildContext context, Sale s) {
    final cs = Theme.of(context).colorScheme;
    return _box(
      context,
      icon: Icons.shopping_bag_outlined,
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${s.qty} × ${s.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        Text(_clock(s.time), style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
      ]),
      trailing: Text(peso(s.total),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.primary)),
    );
  }
}