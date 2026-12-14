import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:tindatrack/models/product.dart';
import 'package:tindatrack/models/sale.dart';
import 'package:tindatrack/models/stock_in.dart';

typedef _Col = CollectionReference<Map<String, dynamic>>;

/// Products, sales and stock-in logs of the signed-in account, kept in Cloud Firestore:
///   users/{uid}/products/{id}, users/{uid}/sales/{autoId}, users/{uid}/stockins/{autoId}
/// Firestore streams (snapshots) push every change into these lists, so the
/// screens update by themselves. Firestore also keeps an offline copy on the
/// phone, so the app keeps working without internet.
class Store extends ChangeNotifier {
  List<Product> products = [];
  List<Sale> sales = [];
  List<StockIn> stockIns = [];
  String _uid = '';
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _pSub, _sSub, _iSub;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  _Col _pc([String? uid]) => _db.collection('users').doc(uid ?? _uid).collection('products');
  _Col _sc([String? uid]) => _db.collection('users').doc(uid ?? _uid).collection('sales');
  _Col _ic([String? uid]) => _db.collection('users').doc(uid ?? _uid).collection('stockins');

  void _sortProducts() =>
      products.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Starts listening to the account's data. Completes when the first
  /// products snapshot arrives (or after a short timeout).
  Future<void> start(String uid) async {
    stop();
    _uid = uid;
    final first = Completer<void>();
    _pSub = _pc().snapshots().listen((snap) {
      products = [for (final d in snap.docs) Product.fromJson({...d.data(), 'id': d.id})];
      _sortProducts();
      notifyListeners();
      if (!first.isCompleted) first.complete();
    }, onError: (_) {
      if (!first.isCompleted) first.complete();
    });
    _sSub = _sc().snapshots().listen((snap) {
      sales = [for (final d in snap.docs) Sale.fromJson(d.data())]
        ..sort((a, b) => a.time.compareTo(b.time));
      notifyListeners();
    }, onError: (_) {});
    _iSub = _ic().snapshots().listen((snap) {
      stockIns = [for (final d in snap.docs) StockIn.fromJson(d.data(), id: d.id)]
        ..sort((a, b) => a.time.compareTo(b.time));
      notifyListeners();
    }, onError: (_) {});
    await first.future.timeout(const Duration(seconds: 6), onTimeout: () {});
  }

  /// Called on sign-out so the next account never sees this one's data.
  void stop() {
    _pSub?.cancel();
    _sSub?.cancel();
    _iSub?.cancel();
    _pSub = _sSub = _iSub = null;
    _uid = '';
    products = [];
    sales = [];
    stockIns = [];
    notifyListeners();
  }

  // ---- error messages ----
  String _friendly(Object e) {
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'You are not allowed to do that. Please sign out and sign in again.';
        case 'unavailable':
          return 'No internet connection. The change will be sent when you are back online.';
        case 'not-found':
          return 'That product no longer exists.';
        case 'resource-exhausted':
          return 'The free usage limit was reached. Please try again later.';
      }
    }
    return 'Something went wrong. Please try again.';
  }

  void _run(Future<void> f, void Function(String message)? onError) {
    unawaited(f.catchError((Object e) {
      onError?.call(_friendly(e));
    }));
  }

  // ---- products (CREATE / UPDATE / DELETE) ----
  void addProduct(Product p, {void Function(String message)? onError}) =>
      _run(_pc().doc(p.id).set(p.toJson()), onError);

  /// Call after editing a product's details (the edit form).
  void update(Product p, {void Function(String message)? onError}) =>
      _run(_pc().doc(p.id).set(p.toJson()), onError);

  void deleteProduct(Product p, {void Function(String message)? onError}) =>
      _run(_pc().doc(p.id).delete(), onError);

  /// Rebuilds screens that show store data (e.g. after a currency change).
  void refresh() => notifyListeners();

  /// Stock in: adds [qty] to the product's stock and saves a log entry, in one batch.
  void stockIn(Product p, int qty,
      {String note = '', void Function(String message)? onError}) {
    final b = _db.batch();
    b.update(_pc().doc(p.id), {'stock': FieldValue.increment(qty)});
    b.set(
        _ic().doc(),
        StockIn(
                productId: p.id,
                name: p.name,
                qty: qty,
                before: p.stock,
                after: p.stock + qty,
                note: note.trim(),
                time: DateTime.now())
            .toJson());
    _run(b.commit(), onError);
  }

  /// Sells [qty] of [p]: lowers its stock and saves the sale in one batch.
  void sell(Product p, int qty, {void Function(String message)? onError}) {
    final b = _db.batch();
    b.update(_pc().doc(p.id), {'stock': FieldValue.increment(-qty)});
    b.set(_sc().doc(),
        Sale(name: p.name, qty: qty, total: p.price * qty, time: DateTime.now()).toJson());
    _run(b.commit(), onError);
  }

  // ---- bulk operations (clear, restore, delete account) ----
  Future<void> _wipe(_Col c, {bool wait = false}) async {
    final snap = await c.get();
    for (var i = 0; i < snap.docs.length; i += 400) {
      final b = _db.batch();
      for (final d in snap.docs.skip(i).take(400)) {
        b.delete(d.reference);
      }
      wait ? await b.commit() : unawaited(b.commit());
    }
  }

  Future<void> _put(_Col c, List<Map<String, dynamic>> rows, {String? idKey}) async {
    for (var i = 0; i < rows.length; i += 400) {
      final b = _db.batch();
      for (final r in rows.skip(i).take(400)) {
        b.set(idKey == null ? c.doc() : c.doc(r[idKey] as String), r);
      }
      unawaited(b.commit());
    }
  }

  Future<void> clearSales() => _wipe(_sc());

  Future<void> clearAll() async {
    await _wipe(_pc());
    await _wipe(_sc());
    await _wipe(_ic());
  }

  Future<void> restoreSales(List<Sale> s) async {
    await _wipe(_sc());
    await _put(_sc(), [for (final x in s) x.toJson()]);
  }

  /// Restores products and sales from a backup. Stock-in logs are kept as they are.
  Future<void> replaceAll(List<Product> p, List<Sale> s) async {
    await _wipe(_pc());
    await _wipe(_sc());
    await _put(_pc(), [for (final x in p) x.toJson()], idKey: 'id');
    await _put(_sc(), [for (final x in s) x.toJson()]);
  }

  /// Removes everything stored for [uid]. Used when the account is deleted.
  Future<void> deleteEverything(String uid) async {
    await _wipe(_pc(uid), wait: true);
    await _wipe(_sc(uid), wait: true);
    await _wipe(_ic(uid), wait: true);
  }

  // ---- reading ----
  List<Sale> forDay(DateTime d) => sales
      .where((s) => s.time.year == d.year && s.time.month == d.month && s.time.day == d.day)
      .toList();

  List<Sale> get today => forDay(DateTime.now());

  /// Most-sold products over the last [days] days (including today).
  List<MapEntry<String, int>> topSellers({int days = 7, int n = 3}) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));
    final m = <String, int>{};
    for (final s in sales) {
      if (!s.time.isBefore(start)) m[s.name] = (m[s.name] ?? 0) + s.qty;
    }
    final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return e.take(n).toList();
  }
}

final store = Store();