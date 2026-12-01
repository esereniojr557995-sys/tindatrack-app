import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tindatrack/models/product.dart';
import 'package:tindatrack/models/sale.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/services/store.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// One saved copy of the shop's data.
class BackupInfo {
  final String key;
  final Map<String, dynamic> data;
  BackupInfo(this.key, this.data);

  DateTime get time =>
      DateTime.tryParse((data['time'] ?? '') as String) ?? DateTime.fromMillisecondsSinceEpoch(0);
  String get reason => (data['reason'] ?? 'Backup') as String;
  int get products => (data['products'] as List?)?.length ?? 0;
  int get sales => (data['sales'] as List?)?.length ?? 0;
}

/// Automatic on-phone backups plus backup-file export/import.
/// On-phone backups are stored per account (keys start with `bk_<account>_`).
class Backup {
  static String get _prefix => 'bk_${settings.ns}';
  static const keepDaily = 7;
  static const keepSafety = 5;

  static bool get _empty => store.products.isEmpty && store.sales.isEmpty;

  static Map<String, dynamic> _data(String reason) => {
        'app': 'tindatrack',
        'version': 1,
        'time': DateTime.now().toIso8601String(),
        'reason': reason,
        'currency': settings.currency,
        'defaultMin': settings.defaultMin,
        'products': store.products.map((e) => e.toJson()).toList(),
        'sales': store.sales.map((e) => e.toJson()).toList(),
      };

  /// One snapshot per day, made the first time the app opens that day.
  static Future<void> autoSnapshot() async {
    if (settings.ns.isEmpty || _empty) return;
    final p = await SharedPreferences.getInstance();
    final n = DateTime.now();
    final key = '${_prefix}auto_${n.year}-${_two(n.month)}-${_two(n.day)}';
    if (p.containsKey(key)) return;
    await p.setString(key, jsonEncode(_data('Daily backup')));
    await _prune(p, '${_prefix}auto_', keepDaily);
  }

  /// Called right before risky actions (clear sales, erase, restore).
  static Future<void> safety(String reason) async {
    if (settings.ns.isEmpty || _empty) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('${_prefix}safe_${DateTime.now().millisecondsSinceEpoch}',
        jsonEncode(_data(reason)));
    await _prune(p, '${_prefix}safe_', keepSafety);
  }

  static Future<void> _prune(SharedPreferences p, String prefix, int keep) async {
    final keys = p.getKeys().where((k) => k.startsWith(prefix)).toList()..sort();
    while (keys.length > keep) {
      await p.remove(keys.removeAt(0));
    }
  }

  static Future<List<BackupInfo>> list() async {
    final p = await SharedPreferences.getInstance();
    final out = <BackupInfo>[];
    for (final k in p.getKeys()) {
      if (!k.startsWith(_prefix)) continue;
      try {
        out.add(BackupInfo(k, jsonDecode(p.getString(k) ?? '{}') as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) => b.time.compareTo(a.time));
    return out;
  }

  static Future<void> deleteAll() async {
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.startsWith(_prefix)).toList()) {
      await p.remove(k);
    }
  }

  /// Replaces current products and sales with the backup's.
  /// Your current data is saved as a safety backup first.
  static Future<void> apply(Map<String, dynamic> data) async {
    await safety('Before restoring a backup');
    final products = (data['products'] as List)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
    final sales =
        (data['sales'] as List).map((e) => Sale.fromJson(e as Map<String, dynamic>)).toList();
    await store.replaceAll(products, sales);
    final cur = data['currency'];
    if (cur is String && cur.isNotEmpty) settings.setCurrency(cur);
    final min = data['defaultMin'];
    if (min is int) settings.setDefaultMin(min);
  }

  // ---- backup file ----

  static Uint8List fileBytes() =>
      Uint8List.fromList(utf8.encode(jsonEncode(_data('Backup file'))));

  static String fileName() {
    final n = DateTime.now();
    return 'tindatrack-backup-${n.year}-${_two(n.month)}-${_two(n.day)}.json';
  }

  /// Reads and checks a backup file. Throws [FormatException] if it isn't one.
  static Map<String, dynamic> parseFile(Uint8List bytes) {
    try {
      final d = jsonDecode(utf8.decode(bytes));
      if (d is Map<String, dynamic> &&
          d['app'] == 'tindatrack' &&
          d['products'] is List &&
          d['sales'] is List) {
        return d;
      }
    } catch (_) {}
    throw const FormatException('That is not a Tindatrack backup file.');
  }
}