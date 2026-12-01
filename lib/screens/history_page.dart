import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tindatrack/models/sale.dart';
import 'package:tindatrack/screens/report_page.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';

String _two(int n) => n.toString().padLeft(2, '0');
double _sum(Iterable<Sale> l) => l.fold<double>(0, (a, s) => a + s.total);

/// Every day that has sales, newest first, grouped by month.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    var first = DateTime(now.year - 1, now.month, now.day);
    if (store.sales.isNotEmpty) {
      final t = store.sales.map((s) => s.time).reduce((a, b) => a.isBefore(b) ? a : b);
      first = DateTime(t.year, t.month, t.day);
    }
    final d = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: first,
      lastDate: now,
      helpText: 'Pick a day',
    );
    if (d == null || !context.mounted) return;

    final list = store.forDay(d)..sort((a, b) => a.time.compareTo(b.time));
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(longDate(d),
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text('No sales on this day.', style: TextStyle(color: cs.onSurfaceVariant)),
                )
              else ...[
                Text('${peso(_sum(list))} from ${list.length} sale${list.length == 1 ? '' : 's'}',
                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView(shrinkWrap: true, children: [
                    for (final s in list) _SaleRow(sale: s),
                  ]),
                ),
              ],
            ]),
          ),
        );
      },
    );
  }

  void _copyCsv(BuildContext context) {
    if (store.sales.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No sales to copy yet')));
      return;
    }
    final b = StringBuffer('Date,Time,Product,Qty,Total\n');
    for (final s in store.sales) {
      final t = s.time;
      final name = s.name.replaceAll('"', '""');
      b.writeln('${t.year}-${_two(t.month)}-${_two(t.day)},${_two(t.hour)}:${_two(t.minute)},'
          '"$name",${s.qty},${s.total.toStringAsFixed(2)}');
    }
    Clipboard.setData(ClipboardData(text: b.toString()));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Copied ${store.sales.length} sales. Paste into Notes, Sheets or Excel.')));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales history'),
        actions: [
          IconButton(
              tooltip: 'Pick a date',
              icon: const Icon(Icons.calendar_month_outlined),
              onPressed: () => _pickDate(context)),
          IconButton(
              tooltip: 'Export PDF report',
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () => showReportSheet(context)),
          IconButton(
              tooltip: 'Copy all sales as CSV',
              icon: const Icon(Icons.copy_all_outlined),
              onPressed: () => _copyCsv(context)),
          const SizedBox(width: 4),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          if (store.sales.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.history, size: 64, color: cs.outline),
                  const SizedBox(height: 12),
                  Text('No sales yet', style: h.titleMedium),
                  const SizedBox(height: 4),
                  Text('Sales you record will show up here, day by day.',
                      textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
                ]),
              ),
            );
          }

          final byDay = <DateTime, List<Sale>>{};
          for (final s in store.sales) {
            final k = DateTime(s.time.year, s.time.month, s.time.day);
            (byDay[k] ??= []).add(s);
          }
          final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));

          final now = DateTime.now();
          final weekStart = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
          final week = _sum(store.sales.where((s) => !s.time.isBefore(weekStart)));
          final month = _sum(store.sales.where((s) => s.time.year == now.year && s.time.month == now.month));
          final all = _sum(store.sales);

          final children = <Widget>[
            Row(children: [
              Expanded(child: _Mini(label: 'This week', value: peso(week))),
              const SizedBox(width: 8),
              Expanded(child: _Mini(label: 'This month', value: peso(month))),
              const SizedBox(width: 8),
              Expanded(child: _Mini(label: 'All time', value: peso(all))),
            ]),
          ];

          int? lastKey;
          for (final d in days) {
            final key = d.year * 100 + d.month;
            if (key != lastKey) {
              lastKey = key;
              final mTotal = _sum(store.sales.where((s) => s.time.year == d.year && s.time.month == d.month));
              children.add(Padding(
                padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
                child: Row(children: [
                  Text(monthYear(d), style: h.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(peso(mTotal),
                      style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
                ]),
              ));
            }
            children.add(_DayCard(day: d, sales: byDay[d]!));
          }

          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: children);
        },
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  final String label, value;
  const _Mini({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 11, color: cs.onPrimaryContainer.withValues(alpha: 0.8))),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: cs.onPrimaryContainer)),
        ),
      ]),
    );
  }
}

class _DayCard extends StatelessWidget {
  final DateTime day;
  final List<Sale> sales;
  const _DayCard({required this.day, required this.sales});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sorted = [...sales]..sort((a, b) => a.time.compareTo(b.time));
    final items = sales.fold<int>(0, (a, s) => a + s.qty);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          title: Row(children: [
            Expanded(
                child: Text(dayLabel(day), style: const TextStyle(fontWeight: FontWeight.w700))),
            Text(peso(_sum(sales)),
                style: TextStyle(fontWeight: FontWeight.w800, color: cs.primary)),
          ]),
          subtitle: Text('$items item${items == 1 ? '' : 's'} in ${sales.length} sale${sales.length == 1 ? '' : 's'}',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [for (final s in sorted) _SaleRow(sale: s)],
        ),
      ),
    );
  }
}

class _SaleRow extends StatelessWidget {
  final Sale sale;
  const _SaleRow({required this.sale});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(
            width: 38,
            child: Text('${sale.qty}×',
                style: TextStyle(fontWeight: FontWeight.w800, color: cs.primary))),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(sale.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(TimeOfDay.fromDateTime(sale.time).format(context),
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ]),
        ),
        Text(peso(sale.total), style: const TextStyle(fontWeight: FontWeight.w700)),
      ]),
    );
  }
}