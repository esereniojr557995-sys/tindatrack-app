import 'package:flutter/material.dart';
import 'package:tindatrack/screens/history_page.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';
import 'package:tindatrack/widgets/brand.dart';

class SummaryPage extends StatelessWidget {
  const SummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final today = store.today;
        final revenue = today.fold<double>(0, (a, s) => a + s.total);
        final items = today.fold<int>(0, (a, s) => a + s.qty);
        final lowItems = store.products.where((p) => p.low).toList();
        final now = DateTime.now();
        final monday = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: now.weekday - 1));
        final week = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];
        final totals = [
          for (final d in week) store.forDay(d).fold<double>(0, (a, s) => a + s.total)
        ];
        final top = store.topSellers(days: now.weekday);

        return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
          // Hero: today's total
          GradientCard(
            padding: const EdgeInsets.all(22),
            borderRadius: BorderRadius.circular(28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(longDate(DateTime.now()),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
              const SizedBox(height: 14),
              Text('Sales today',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              Text(peso(revenue),
                  style: h.displaySmall?.copyWith(
                      color: marigold, fontWeight: FontWeight.w800, letterSpacing: -1)),
              const SizedBox(height: 18),
              Row(children: [
                _Stat(value: '$items', label: 'items sold'),
                Container(
                    width: 1,
                    height: 32,
                    margin: const EdgeInsets.symmetric(horizontal: 22),
                    color: Colors.white.withValues(alpha: 0.25)),
                _Stat(value: '${today.length}', label: 'transactions'),
              ]),
            ]),
          ),

          // Last 7 days
          const SizedBox(height: 24),
          _SectionTitle(Icons.bar_chart_rounded, brandTeal, "This week"),
          const SizedBox(height: 8),
          _WeekChart(days: week, totals: totals, todayIndex: now.weekday - 1),

          // Best sellers
          if (top.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle(Icons.emoji_events_outlined, accentGold, "Best sellers this week"),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: Column(children: [
                for (var i = 0; i < top.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      SizedBox(
                          width: 28,
                          child: Text('${i + 1}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, color: cs.primary))),
                      Expanded(
                          child: Text(top[i].key,
                              style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text('${top[i].value} sold',
                          style: TextStyle(color: cs.onSurfaceVariant)),
                    ]),
                  ),
              ]),
            ),
          ],

          // Low stock
          const SizedBox(height: 24),
          _SectionTitle(Icons.warning_amber_rounded, accentCoral, "Needs restocking"),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: lowItems.isEmpty ? cs.primaryContainer : cs.errorContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: lowItems.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(children: [
                      Icon(Icons.check_circle, color: cs.primary),
                      const SizedBox(width: 10),
                      Text('Everything is stocked up',
                          style: TextStyle(color: cs.onPrimaryContainer)),
                    ]),
                  )
                : Column(children: [
                    for (final p in lowItems)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Icon(Icons.warning_amber_rounded, color: cs.error, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(p.name,
                                  style: TextStyle(
                                      color: cs.onErrorContainer,
                                      fontWeight: FontWeight.w600))),
                          Text('${p.stock} left',
                              style: TextStyle(
                                  color: cs.error, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                  ]),
          ),

          // Receipt-style sales list
          const SizedBox(height: 24),
          _SectionTitle(Icons.receipt_long_outlined, heroGreen, "Today's sales"),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: today.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                        'No sales yet. Tap a product in Inventory to record one.',
                        style: TextStyle(color: cs.onSurfaceVariant)),
                  )
                : Column(children: [
                    for (final s in today.reversed)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(children: [
                          SizedBox(
                              width: 38,
                              child: Text('${s.qty}×',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800, color: cs.primary))),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.name,
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text(TimeOfDay.fromDateTime(s.time).format(context),
                                      style: TextStyle(
                                          fontSize: 12, color: cs.onSurfaceVariant)),
                                ]),
                          ),
                          Text(peso(s.total),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    const SizedBox(height: 6),
                    const _Dashed(),
                    const SizedBox(height: 10),
                    Row(children: [
                      const Text('Total',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      Text(peso(revenue),
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800, color: cs.primary)),
                    ]),
                  ]),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const HistoryPage())),
            icon: const Icon(Icons.history),
            label: const Text('See all past days'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ]);
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
      Text(label,
          style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75))),
    ]);
  }
}

class _Dashed extends StatelessWidget {
  const _Dashed();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.outlineVariant;
    return LayoutBuilder(builder: (_, box) {
      final n = (box.maxWidth / 8).floor();
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(n, (_) => Container(width: 4, height: 1.5, color: c)),
      );
    });
  }
}

class _WeekChart extends StatelessWidget {
  final List<DateTime> days;
  final List<double> totals;
  final int todayIndex;
  const _WeekChart(
      {required this.days, required this.totals, required this.todayIndex});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maxV = totals.fold<double>(0, (a, b) => b > a ? b : a);
    final weekTotal = totals.fold<double>(0, (a, b) => a + b);
    final last = todayIndex;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(peso(weekTotal),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const Spacer(),
          Text('this week', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 120,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < totals.length; i++)
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    height: maxV == 0 ? 4 : 4 + 84 * totals[i] / maxV,
                    decoration: BoxDecoration(
                      color: i == last ? cs.primary : cs.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(shortDay(days[i]),
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == last ? FontWeight.w800 : FontWeight.w500,
                          color: i == last ? cs.primary : cs.onSurfaceVariant)),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _SectionTitle(this.icon, this.color, this.text);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = (dark && color == heroGreen) ? brandTeal : color;
    return Row(children: [
      Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
            color: c.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(9)),
        child: Icon(icon, size: 18, color: c),
      ),
      const SizedBox(width: 10),
      Text(text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700)),
    ]);
  }
}