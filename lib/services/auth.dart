import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tindatrack/services/backup.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/services/store.dart';

/// Register, sign in and sign out with Firebase Authentication:
///  - email and password, with email verification
///  - Google sign-in
/// When a user signs in, their profile and shop data load from Cloud Firestore.
class Auth extends ChangeNotifier {
  static const unverifiedMsg =
      'Please verify your email first. Open the link we sent you (check spam too), then sign in.';

  final FirebaseAuth _fa = FirebaseAuth.instance;
  User? user;
  StreamSubscription<User?>? _sub;

  bool get signedIn => user != null;

  /// True when the account uses an email and password (not Google).
  bool get hasPassword => user?.providerData.any((p) => p.providerId == 'password') ?? false;

  /// Call once after Firebase.initializeApp. Waits for the first auth state.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final first = Completer<void>();
    _sub = _fa.authStateChanges().listen((u) async {
      // "Keep me signed in" was unticked: sign out when the app starts again.
      if (u != null && !first.isCompleted && !(prefs.getBool('remember') ?? true)) {
        await _fa.signOut();
        return;
      }
      await _onUser(u);
      if (!first.isCompleted) first.complete();
    });
    await first.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  bool _unverified(User u) =>
      !u.emailVerified && u.providerData.any((p) => p.providerId == 'password');

  Future<void> _onUser(User? u) async {
    if (u == null || _unverified(u)) {
      // Not signed in, or an email account that has not been verified yet.
      navKey.currentState?.popUntil((r) => r.isFirst);
      user = null;
      store.stop();
      settings.close();
    } else {
      user = u;
      await settings.open(u.uid, email: u.email ?? '');
      await store.start(u.uid);
      await Backup.autoSnapshot();
    }
    notifyListeners();
  }

  String _msg(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'The password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'requires-recent-login':
        return 'Please sign in again and retry.';
      default:
        return 'Something went wrong (${e.code}). Please try again.';
    }
  }

  /// Creates the account, sends the verification email and signs out.
  /// Returns an error message, or null on success.
  Future<String?> register({
    required String name,
    required String shop,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _fa.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      final u = cred.user!;
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
        'name': name.trim(),
        'shop': shop.trim(),
        'email': email.trim().toLowerCase(),
        'currency': '₱',
        'defaultMin': 5,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 10), onTimeout: () {});
      (await SharedPreferences.getInstance()).setBool('remember', true);
      await u.sendEmailVerification();
      await _fa.signOut(); // they sign in after verifying their email
      return null;
    } on FirebaseAuthException catch (e) {
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> signIn(String email, String password, {bool remember = true}) async {
    try {
      final cred = await _fa.signInWithEmailAndPassword(email: email.trim(), password: password);
      var u = cred.user;
      if (u != null && !u.emailVerified) {
        await u.reload(); // pick up a verification done since the last sign in
        u = _fa.currentUser;
      }
      if (u != null && !u.emailVerified) {
        await _fa.signOut();
        return unverifiedMsg;
      }
      (await SharedPreferences.getInstance()).setBool('remember', remember);
      if (user == null) await _onUser(u); // verified just now: open the session
      return null;
    } on FirebaseAuthException catch (e) {
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Sends the verification email again. Returns an error message or null.
  Future<String?> resendVerification(String email, String password) async {
    try {
      final cred = await _fa.signInWithEmailAndPassword(email: email.trim(), password: password);
      final u = cred.user;
      if (u != null && !u.emailVerified) {
        await u.sendEmailVerification();
        await _fa.signOut();
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Google sign-in through Firebase. A first-time Google user is then asked
  /// for a shop name (see ProfileSetupPage).
  Future<String?> signInWithGoogle() async {
    try {
      await _fa.signInWithProvider(GoogleAuthProvider());
      (await SharedPreferences.getInstance()).setBool('remember', true);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'canceled' || e.code == 'web-context-canceled' || e.code == 'popup-closed-by-user') {
        return null; // the user closed the Google window
      }
      return _msg(e);
    } catch (_) {
      return 'Google sign-in failed. Please try again.';
    }
  }

  /// Saves the name and shop name of a user who signed in with Google.
  Future<void> completeProfile(String name, String shop) async {
    final u = _fa.currentUser;
    if (u == null) return;
    settings.setProfile(name.trim(), shop.trim());
    await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
      'name': name.trim(),
      'shop': shop.trim(),
      'email': (u.email ?? '').toLowerCase(),
      'currency': '₱',
      'defaultMin': 5,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)).timeout(const Duration(seconds: 10), onTimeout: () {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> signOut() => _fa.signOut();

  /// Sends a password reset link to [email]. Returns an error message or null.
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _fa.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return null; // do not reveal which emails exist
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<void> _reauth(User u, String password) async {
    if (u.providerData.any((p) => p.providerId == 'password')) {
      await u.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: u.email!, password: password));
    } else {
      await u.reauthenticateWithProvider(GoogleAuthProvider());
    }
  }

  Future<String?> changePassword(String oldPassword, String newPassword) async {
    final u = _fa.currentUser;
    if (u == null || u.email == null) return 'You are not signed in.';
    try {
      await _reauth(u, oldPassword);
      await u.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Current password is wrong.';
      }
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<void> updateProfile(String name, String shop) async {
    final u = _fa.currentUser;
    if (u == null) return;
    settings.setProfile(name.trim(), shop.trim());
    unawaited(FirebaseFirestore.instance
        .collection('users')
        .doc(u.uid)
        .set({'name': name.trim(), 'shop': shop.trim()}, SetOptions(merge: true)));
  }

  /// Deletes the account and everything stored for it.
  /// Email accounts need their password; Google accounts sign in with Google again.
  /// Returns an error message, or null on success.
  Future<String?> deleteAccount(String password) async {
    final u = _fa.currentUser;
    if (u == null) return 'You are not signed in.';
    try {
      await _reauth(u, password);
      await store.deleteEverything(u.uid);
      await FirebaseFirestore.instance.collection('users').doc(u.uid).delete();
      await Backup.deleteAll();
      await u.delete(); // the auth listener then returns the app to the sign-in screen
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'That password is wrong.';
      }
      return _msg(e);
    } catch (_) {
      return 'Could not delete the account. Please try again.';
    }
  }
}

final auth = Auth();