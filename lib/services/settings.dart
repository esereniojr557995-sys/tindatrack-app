import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tindatrack/services/store.dart';

/// Lets us close open dialogs/screens when the user signs out.
final navKey = GlobalKey<NavigatorState>();

/// Profile and preferences of the signed-in account.
/// They live in the Firestore document users/{uid}, so they follow the account
/// to any phone. The light/dark choice is kept on the phone.
class Settings extends ChangeNotifier {
  late SharedPreferences _p;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  String uid = '';
  String ns = ''; // key prefix for this account's local backups
  String ownerName = '', shopName = '', email = '';
  String currency = '₱';
  int defaultMin = 5;
  ThemeMode themeMode = ThemeMode.system;
  DateTime? lastBackup;

  bool get profileComplete => ownerName.trim().isNotEmpty && shopName.trim().isNotEmpty;

  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    themeMode = ThemeMode.values[_p.getInt('s_theme') ?? 0];
  }

  /// Starts listening to the account's profile document.
  Future<void> open(String uid, {required String email}) async {
    await _sub?.cancel();
    this.uid = uid;
    ns = 'u${uid}_';
    this.email = email;
    final first = Completer<void>();
    _sub = _doc.snapshots().listen((d) {
      final m = d.data() ?? {};
      ownerName = (m['name'] ?? '') as String;
      shopName = (m['shop'] ?? '') as String;
      currency = (m['currency'] ?? '₱') as String;
      defaultMin = (m['defaultMin'] as num?)?.toInt() ?? 5;
      lastBackup = DateTime.tryParse((m['lastBackup'] ?? '') as String);
      notifyListeners();
      if (!first.isCompleted) first.complete();
    }, onError: (_) {
      if (!first.isCompleted) first.complete();
    });
    await first.future.timeout(const Duration(seconds: 6), onTimeout: () {});
  }

  void close() {
    _sub?.cancel();
    _sub = null;
    uid = ns = ownerName = shopName = email = '';
    currency = '₱';
    defaultMin = 5;
    lastBackup = null;
    notifyListeners();
  }

  void setProfile(String name, String shop) {
    ownerName = name;
    shopName = shop;
    notifyListeners();
  }

  void setTheme(ThemeMode m) {
    themeMode = m;
    _p.setInt('s_theme', m.index);
    notifyListeners();
  }

  void setCurrency(String c) {
    currency = c;
    if (uid.isNotEmpty) unawaited(_doc.set({'currency': c}, SetOptions(merge: true)));
    notifyListeners();
    store.refresh();
  }

  void setDefaultMin(int v) {
    defaultMin = v.clamp(0, 999);
    if (uid.isNotEmpty) unawaited(_doc.set({'defaultMin': defaultMin}, SetOptions(merge: true)));
    notifyListeners();
  }

  Future<void> markBackedUp() async {
    lastBackup = DateTime.now();
    if (uid.isNotEmpty) {
      unawaited(_doc.set({'lastBackup': lastBackup!.toIso8601String()}, SetOptions(merge: true)));
    }
    notifyListeners();
  }
}

final settings = Settings();