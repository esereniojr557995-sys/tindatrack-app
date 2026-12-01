class Sale {
  String name;
  int qty;
  double total;
  DateTime time;

  Sale({required this.name, required this.qty, required this.total, required this.time});

  Map<String, dynamic> toJson() =>
      {'name': name, 'qty': qty, 'total': total, 'time': time.toIso8601String()};

  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
        name: j['name'],
        qty: j['qty'],
        total: (j['total'] as num).toDouble(),
        time: DateTime.parse(j['time']),
      );
}
