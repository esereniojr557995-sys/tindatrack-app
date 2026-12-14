class StockIn {
  final String id;
  final String productId;
  final String name;
  final int qty;
  final int before;
  final int after;
  final String note;
  final DateTime time;

  StockIn({
    this.id = '',
    required this.productId,
    required this.name,
    required this.qty,
    required this.before,
    required this.after,
    this.note = '',
    required this.time,
  });

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'qty': qty,
        'before': before,
        'after': after,
        'note': note,
        'time': time.toIso8601String(),
      };

  factory StockIn.fromJson(Map<String, dynamic> j, {String id = ''}) => StockIn(
        id: id,
        productId: (j['productId'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        qty: (j['qty'] as num?)?.toInt() ?? 0,
        before: (j['before'] as num?)?.toInt() ?? 0,
        after: (j['after'] as num?)?.toInt() ?? 0,
        note: (j['note'] ?? '') as String,
        time: DateTime.tryParse((j['time'] ?? '') as String) ?? DateTime.now(),
      );
}