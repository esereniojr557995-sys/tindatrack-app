import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:tindatrack/services/report.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';

/// Bottom sheet: pick the period for the PDF report.
void showReportSheet(BuildContext context) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: now.weekday - 1));
  final sunday = monday.add(const Duration(days: 6));
  final monthStart = DateTime(now.year, now.month, 1);
  final monthEnd = DateTime(now.year, now.month + 1, 0);
  final lastStart = DateTime(now.year, now.month - 1, 1);
  final lastEnd = DateTime(now.year, now.month, 0);

  DateTime firstSale = today;
  for (final s in store.sales) {
    if (s.time.isBefore(firstSale)) firstSale = DateTime(s.time.year, s.time.month, s.time.day);
  }

  void open(DateTime from, DateTime to, String label) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day, 23, 59, 59);
    final has = store.sales.any((s) => !s.time.isBefore(start) && !s.time.isAfter(end));
    if (!has) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No sales in this period')));
      return;
    }
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => ReportPreviewPage(from: from, to: to, label: label)));
  }

  Widget option(BuildContext ctx, IconData icon, String title, String sub, VoidCallback onTap) =>
      ListTile(
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sub),
        onTap: () {
          Navigator.pop(ctx);
          onTap();
        },
      );

  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Export PDF report',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            ),
          ),
          option(ctx, Icons.today_outlined, 'Today', shortDate(today),
              () => open(today, today, 'Today, ${shortDate(today)}')),
          option(ctx, Icons.view_week_outlined, 'This week',
              '${shortDate(monday)} to ${shortDate(sunday)}',
              () => open(monday, sunday, '${shortDate(monday)} - ${shortDate(sunday)}')),
          option(ctx, Icons.calendar_view_month_outlined, 'This month', monthYear(now),
              () => open(monthStart, monthEnd, monthYear(now))),
          option(ctx, Icons.history_toggle_off, 'Last month', monthYear(lastStart),
              () => open(lastStart, lastEnd, monthYear(lastStart))),
          option(ctx, Icons.all_inclusive, 'All time', 'Since ${shortDate(firstSale)}',
              () => open(firstSale, today, 'All time (${shortDate(firstSale)} - ${shortDate(today)})')),
          option(ctx, Icons.date_range_outlined, 'Custom range', 'Pick start and end dates', () async {
            final r = await showDateRangePicker(
              context: context,
              firstDate: DateTime(now.year - 5),
              lastDate: now,
              initialDateRange: DateTimeRange(start: monday, end: today),
            );
            if (r == null || !context.mounted) return;
            open(r.start, r.end, '${shortDate(r.start)} - ${shortDate(r.end)}');
          }),
          const SizedBox(height: 8),
        ]),
      ),
    ),
  );
}

/// Shows the generated PDF with built-in Share, Print and Save buttons.
class ReportPreviewPage extends StatelessWidget {
  final DateTime from, to;
  final String label;
  const ReportPreviewPage({super.key, required this.from, required this.to, required this.label});

  @override
  Widget build(BuildContext context) {
    final safe = label.replaceAll(RegExp(r'[^A-Za-z0-9 \-]'), '').trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Sales report')),
      body: PdfPreview(
        build: (format) => buildSalesReport(from: from, to: to, period: label),
        pdfFileName: 'Sales Report - $safe.pdf',
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
      ),
    );
  }
}