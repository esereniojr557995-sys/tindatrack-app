import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:tindatrack/models/sale.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/services/store.dart';
import 'package:tindatrack/utils/format.dart';

/// Builds a professional sales report PDF for [from]..[to] (inclusive days).
Future<Uint8List> buildSalesReport({
  required DateTime from,
  required DateTime to,
  required String period,
}) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));

  final green = PdfColor.fromHex('#0B4F3A');
  final gold = PdfColor.fromHex('#F2B600');
  final light = PdfColor.fromHex('#E8F5EE');
  final zebra = PdfColor.fromHex('#F6F9F7');
  final line = PdfColor.fromHex('#D5DDD9');
  const grey = PdfColors.grey700;

  final now = DateTime.now();
  final start = DateTime(from.year, from.month, from.day);
  final lastDay = DateTime(to.year, to.month, to.day);
  final end = DateTime(to.year, to.month, to.day, 23, 59, 59);

  // ---- data ----
  final sales = store.sales
      .where((s) => !s.time.isBefore(start) && !s.time.isAfter(end))
      .toList()
    ..sort((a, b) => a.time.compareTo(b.time));

  final revenue = sales.fold<double>(0, (a, s) => a + s.total);
  final items = sales.fold<int>(0, (a, s) => a + s.qty);
  final count = sales.length;
  final avg = count == 0 ? 0.0 : revenue / count;

  final byDay = <DateTime, List<Sale>>{};
  for (final s in sales) {
    final k = DateTime(s.time.year, s.time.month, s.time.day);
    (byDay[k] ??= []).add(s);
  }
  final dayKeys = byDay.keys.toList()..sort();
  double dayTotal(DateTime d) =>
      (byDay[d] ?? const <Sale>[]).fold<double>(0, (a, s) => a + s.total);

  DateTime? bestDay;
  var bestVal = -1.0;
  for (final d in dayKeys) {
    final v = dayTotal(d);
    if (v > bestVal) {
      bestVal = v;
      bestDay = d;
    }
  }

  final qtyBy = <String, int>{};
  final revBy = <String, double>{};
  for (final s in sales) {
    qtyBy[s.name] = (qtyBy[s.name] ?? 0) + s.qty;
    revBy[s.name] = (revBy[s.name] ?? 0) + s.total;
  }
  final productNames = revBy.keys.toList()..sort((a, b) => revBy[b]!.compareTo(revBy[a]!));

  final rangeDays = <DateTime>[];
  for (var d = start; !d.isAfter(lastDay); d = DateTime(d.year, d.month, d.day + 1)) {
    rangeDays.add(d);
  }
  final multiDay = rangeDays.length > 1;

  final lowProducts = store.products.where((p) => p.low).toList()
    ..sort((a, b) => a.stock.compareTo(b.stock));
  final inventoryValue = store.products.fold<double>(0, (a, p) => a + p.price * p.stock);

  // ---- small building blocks ----
  pw.Widget cell(String t,
          {bool header = false, bool strong = false, pw.TextAlign align = pw.TextAlign.left}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: pw.Text(
          t,
          textAlign: align,
          style: pw.TextStyle(
            fontSize: 9,
            color: header ? PdfColors.white : PdfColors.black,
            fontWeight: (header || strong) ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );

  pw.Widget table({
    required List<String> headers,
    required List<List<String>> rows,
    required Map<int, pw.TableColumnWidth> widths,
    Set<int> rightCols = const {},
    List<String>? footer,
  }) {
    pw.TextAlign al(int i) => rightCols.contains(i) ? pw.TextAlign.right : pw.TextAlign.left;
    return pw.Table(
      columnWidths: widths,
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: line, width: 0.5),
        bottom: pw.BorderSide(color: line, width: 0.5),
      ),
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(color: green),
          children: [
            for (var i = 0; i < headers.length; i++) cell(headers[i], header: true, align: al(i)),
          ],
        ),
        for (var r = 0; r < rows.length; r++)
          pw.TableRow(
            decoration: r.isOdd ? pw.BoxDecoration(color: zebra) : null,
            children: [
              for (var i = 0; i < rows[r].length; i++) cell(rows[r][i], align: al(i)),
            ],
          ),
        if (footer != null)
          pw.TableRow(
            decoration: pw.BoxDecoration(color: light),
            children: [
              for (var i = 0; i < footer.length; i++) cell(footer[i], strong: true, align: al(i)),
            ],
          ),
      ],
    );
  }

  pw.Widget h2(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
        child: pw.Row(children: [
          pw.Container(width: 3, height: 12, color: gold),
          pw.SizedBox(width: 6),
          pw.Text(t,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: green)),
        ]),
      );

  pw.Widget kpi(String label, String value, {double size = 14}) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(color: light, borderRadius: pw.BorderRadius.circular(6)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: grey)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: size, fontWeight: pw.FontWeight.bold, color: green)),
          ]),
        ),
      );

  pw.Widget kpiRow(List<pw.Widget> cards) => pw.Row(children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) pw.SizedBox(width: 8),
          cards[i],
        ],
      ]);

  pw.Widget barChart() {
    final totals = {for (final d in rangeDays) d: dayTotal(d)};
    final maxV = totals.values.fold<double>(0, (a, b) => b > a ? b : a);
    return pw.Container(
      height: 105,
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        for (final d in rangeDays)
          pw.Expanded(
            child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
              pw.Container(
                margin: const pw.EdgeInsets.symmetric(horizontal: 1.5),
                height: maxV == 0 ? 1 : 1 + 78 * (totals[d] ?? 0) / maxV,
                decoration: pw.BoxDecoration(
                    color: green, borderRadius: pw.BorderRadius.circular(2)),
              ),
              pw.SizedBox(height: 3),
              pw.Text('${d.day}', style: const pw.TextStyle(fontSize: 7, color: grey)),
            ]),
          ),
      ]),
    );
  }

  // ---- document ----
  final doc = pw.Document(
    title: 'Sales Report - $period',
    author: settings.shopName,
    creator: 'Tindatrack',
  );

  doc.addPage(pw.MultiPage(
    pageTheme: pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 40),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    ),
    header: (c) => c.pageNumber == 1
        ? pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 14),
            padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration:
                pw.BoxDecoration(color: green, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text(settings.shopName,
                      style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white)),
                  pw.SizedBox(height: 3),
                  pw.Text('Sales Report',
                      style: pw.TextStyle(
                          fontSize: 11, fontWeight: pw.FontWeight.bold, color: gold)),
                ]),
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                  pw.Text(period,
                      style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white)),
                  pw.SizedBox(height: 3),
                  pw.Text('Generated ${shortDate(now)}',
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey300)),
                ]),
              ],
            ),
          )
        : pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            padding: const pw.EdgeInsets.only(bottom: 6),
            decoration: pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: line, width: 0.5))),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('${settings.shopName} - Sales Report',
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold, color: green)),
              pw.Text(period, style: const pw.TextStyle(fontSize: 9, color: grey)),
            ]),
          ),
    footer: (c) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: line, width: 0.5))),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(
            '${settings.shopName} - Generated by Tindatrack on ${shortDate(now)}, ${timeText(now)}',
            style: const pw.TextStyle(fontSize: 7, color: grey)),
        pw.Text('Page ${c.pageNumber} of ${c.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: grey)),
      ]),
    ),
    build: (c) => [
      // Report details
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text('Prepared by: ${settings.ownerName}',
            style: const pw.TextStyle(fontSize: 9, color: grey)),
        pw.Text('Period: $period', style: const pw.TextStyle(fontSize: 9, color: grey)),
        pw.Text(
            'Based on $count transaction${count == 1 ? '' : 's'}',
            style: const pw.TextStyle(fontSize: 9, color: grey)),
      ]),

      // Summary
      h2('Summary'),
      kpiRow([
        kpi('Total sales', peso(revenue), size: 15),
        kpi('Transactions', '$count'),
        kpi('Items sold', '$items'),
        kpi('Average sale', peso(avg)),
      ]),
      pw.SizedBox(height: 8),
      kpiRow([
        kpi('Top product', productNames.isEmpty ? '-' : productNames.first, size: 11),
        kpi('Best day',
            bestDay == null ? '-' : '${shortDay(bestDay)}, ${shortDate(bestDay)}\n${peso(bestVal)}',
            size: 10),
        kpi('Days with sales', '${dayKeys.length}'),
      ]),

      // Daily chart + table
      if (multiDay && rangeDays.length <= 31) ...[
        h2('Daily sales'),
        barChart(),
        pw.SizedBox(height: 2),
        pw.Text('Bars show total sales per day. Numbers are the day of the month.',
            style: const pw.TextStyle(fontSize: 7, color: grey)),
      ],
      if (multiDay) ...[
        h2('Daily breakdown'),
        table(
          headers: ['Date', 'Transactions', 'Items', 'Sales'],
          widths: {
            0: const pw.FlexColumnWidth(3),
            1: const pw.FlexColumnWidth(1.5),
            2: const pw.FlexColumnWidth(1),
            3: const pw.FlexColumnWidth(1.6),
          },
          rightCols: {1, 2, 3},
          rows: [
            for (final d in dayKeys)
              [
                '${shortDay(d)}, ${shortDate(d)}',
                '${byDay[d]!.length}',
                '${byDay[d]!.fold<int>(0, (a, s) => a + s.qty)}',
                peso(dayTotal(d)),
              ],
          ],
          footer: ['Total', '$count', '$items', peso(revenue)],
        ),
      ],

      // Products
      h2('Product performance'),
      table(
        headers: ['#', 'Product', 'Qty sold', 'Sales', 'Share'],
        widths: {
          0: const pw.FixedColumnWidth(26),
          1: const pw.FlexColumnWidth(4),
          2: const pw.FlexColumnWidth(1.2),
          3: const pw.FlexColumnWidth(1.6),
          4: const pw.FlexColumnWidth(1.1),
        },
        rightCols: {2, 3, 4},
        rows: [
          for (var i = 0; i < productNames.length; i++)
            [
              '${i + 1}',
              productNames[i],
              '${qtyBy[productNames[i]]}',
              peso(revBy[productNames[i]]!),
              revenue == 0 ? '-' : '${(revBy[productNames[i]]! / revenue * 100).toStringAsFixed(1)}%',
            ],
        ],
        footer: ['', 'Total', '$items', peso(revenue), '100%'],
      ),

      // Transactions
      h2('Transaction details'),
      table(
        headers: ['Date', 'Time', 'Product', 'Qty', 'Unit price', 'Total'],
        widths: {
          0: const pw.FlexColumnWidth(2.2),
          1: const pw.FlexColumnWidth(1.3),
          2: const pw.FlexColumnWidth(3),
          3: const pw.FlexColumnWidth(0.8),
          4: const pw.FlexColumnWidth(1.4),
          5: const pw.FlexColumnWidth(1.5),
        },
        rightCols: {3, 4, 5},
        rows: [
          for (final s in sales)
            [
              shortDate(s.time),
              timeText(s.time),
              s.name,
              '${s.qty}',
              peso(s.qty == 0 ? 0 : s.total / s.qty),
              peso(s.total),
            ],
        ],
        footer: ['', '', 'Total', '$items', '', peso(revenue)],
      ),

      // Inventory snapshot
      h2('Inventory status (as of ${shortDate(now)})'),
      kpiRow([
        kpi('Products', '${store.products.length}'),
        kpi('Need restocking', '${lowProducts.length}'),
        kpi('Stock value at selling price', peso(inventoryValue), size: 12),
      ]),
      pw.SizedBox(height: 8),
      if (lowProducts.isEmpty)
        pw.Text('All products are above their low-stock level.',
            style: const pw.TextStyle(fontSize: 9, color: grey))
      else
        table(
          headers: ['Product', 'In stock', 'Alert level', 'Status'],
          widths: {
            0: const pw.FlexColumnWidth(4),
            1: const pw.FlexColumnWidth(1.2),
            2: const pw.FlexColumnWidth(1.2),
            3: const pw.FlexColumnWidth(1.5),
          },
          rightCols: {1, 2},
          rows: [
            for (final p in lowProducts)
              [p.name, '${p.stock}', '${p.minStock}', p.stock <= 0 ? 'Out of stock' : 'Low stock'],
          ],
        ),

      pw.SizedBox(height: 16),
      pw.Text(
          'Amounts are shown in ${settings.currency}. Figures are based on sales recorded in Tindatrack on this device.',
          style: pw.TextStyle(fontSize: 7, color: grey, fontStyle: pw.FontStyle.italic)),
    ],
  ));

  return doc.save();
}