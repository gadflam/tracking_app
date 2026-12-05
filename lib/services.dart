import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'models.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();
final _db = FirebaseFirestore.instance;
final _auth = FirebaseAuth.instance;

class AppError implements Exception {
  AppError(this.message);
  final String message;
}

String errorText(Object e) {
  if (e is AppError) return e.message;
  // FirebaseAuthException must come first: it is a kind of FirebaseException.
  if (e is FirebaseAuthException) {
    return switch (e.code) {
      'email-already-in-use' => 'This email is already registered. Try signing in.',
      'invalid-email' => 'Please enter a valid email address.',
      'weak-password' => 'Password is too weak. Use at least 6 characters.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Incorrect email or password.',
      'user-disabled' => 'This account has been disabled. Contact the admin.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'network-request-failed' => 'No internet connection. Please check your network.',
      _ => 'Something went wrong. Please try again.',
    };
  }
  if (e is FirebaseException) {
    return switch (e.code) {
      'permission-denied' || 'unauthorized' => "You don't have permission to do this.",
      'unavailable' => 'Service unavailable. Check your connection and try again.',
      _ => 'Something went wrong. Please try again.',
    };
  }
  return 'Something went wrong. Please try again.';
}

class AuthService {
  static Stream<User?> get changes => _auth.authStateChanges();
  static User? get current => _auth.currentUser;

  static Future<void> signIn(String email, String pass) =>
      _auth.signInWithEmailAndPassword(email: email, password: pass);

  // Self-registration always creates a plain "user". The admin promotes roles later.
  static Future<void> register(String name, String email, String pass) async {
    final c = await _auth.createUserWithEmailAndPassword(email: email, password: pass);
    await _db.doc('users/${c.user!.uid}').set({
      'name': name,
      'email': email.toLowerCase(),
      'role': 'user',
    });
  }

  static Future<void> signOut() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        // So the next person using this phone doesn't get this user's notifications.
        await _db.doc('users/$uid').update({'fcmToken': FieldValue.delete()});
      } catch (_) {}
    }
    await _auth.signOut();
  }
}

class DataService {
  static Stream<AppUser?> user(String uid) =>
      _db.doc('users/$uid').snapshots().map((d) => d.exists ? AppUser.fromDoc(d) : null);

  static Stream<List<AppUser>> allUsers() => _db
      .collection('users')
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  static Future<void> setRole(String uid, Role role) =>
      _db.doc('users/$uid').update({'role': role.name});

  static List<Shipment> _sorted(QuerySnapshot s) {
    final l = s.docs.map(Shipment.fromDoc).toList();
    l.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return l;
  }

  static Stream<List<Shipment>> myShipments(String uid) => _db
      .collection('shipments')
      .where('customerId', isEqualTo: uid)
      .snapshots()
      .map(_sorted);

  static Stream<List<Shipment>> allShipments() =>
      _db.collection('shipments').snapshots().map(_sorted);

  static Stream<List<ShipmentEvent>> events(String shipmentNo) => _db
      .collection('shipments/$shipmentNo/events')
      .orderBy('at')
      .snapshots()
      .map((s) => s.docs.map(ShipmentEvent.fromDoc).toList());
    /// Admin: move a shipment to another customer (fixes a wrong email).
  static Future<void> changeCustomer({
    required String shipmentNo,
    required String customerEmail,
  }) async {
    final ref = _db.doc('shipments/$shipmentNo');
    if (!(await ref.get()).exists) throw AppError('Shipment not found.');
    final q = await _db
        .collection('users')
        .where('email', isEqualTo: customerEmail.trim().toLowerCase())
        .limit(1)
        .get();
    if (q.docs.isEmpty) throw AppError('No customer account found with this email.');
    await ref.update({'customerId': q.docs.first.id});
  }
  /// Operation: set the status. Two writes: current status + a history event.
  /// A new shipment needs the customer's email so we can link it to his account.
  static Future<void> updateStatus({
    required String shipmentNo,
    required ShipmentStatus status,
    String? customerEmail,
  }) async {
    final uid = _auth.currentUser!.uid;
    final ref = _db.doc('shipments/$shipmentNo');
    final snap = await ref.get();
    final data = <String, dynamic>{
      'status': status.key,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
    };
    if (!snap.exists) {
      final email = (customerEmail ?? '').trim().toLowerCase();
      if (email.isEmpty) {
        throw AppError('This is a new shipment. Enter the customer email.');
      }
      final q = await _db.collection('users').where('email', isEqualTo: email).limit(1).get();
      if (q.docs.isEmpty) throw AppError('No customer account found with this email.');
      data['customerId'] = q.docs.first.id;
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    final batch = _db.batch();
    batch.set(ref, data, SetOptions(merge: true));
    batch.set(ref.collection('events').doc(), {
      'status': status.key,
      'at': FieldValue.serverTimestamp(),
      'by': uid,
    });
    await batch.commit();
  }

    /// One shipment by number, or null if it doesn't exist yet.
  static Future<Shipment?> getShipment(String shipmentNo) async {
    if (shipmentNo.isEmpty || shipmentNo.contains('/')) return null;
    final d = await _db.doc('shipments/$shipmentNo').get();
    return d.exists ? Shipment.fromDoc(d) : null;
  }
  
    // ---- Search helpers for the Operation screen ----
  static final Map<String, String> _emailCache = {};

  /// Shipments whose number starts with [prefix] (max 5).
  static Future<List<Shipment>> searchShipments(String prefix) async {
    final p = prefix.trim().toUpperCase();
    if (p.isEmpty) return [];
    final s = await _db
        .collection('shipments')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: p)
        .where(FieldPath.documentId, isLessThan: '$p\uf8ff')
        .limit(5)
        .get();
    return s.docs.map(Shipment.fromDoc).toList();
  }

  /// Customer accounts whose email starts with [prefix] (max 5).
  static Future<List<AppUser>> searchCustomers(String prefix) async {
    final p = prefix.trim().toLowerCase();
    if (p.isEmpty) return [];
    final s = await _db
        .collection('users')
        .where('email', isGreaterThanOrEqualTo: p)
        .where('email', isLessThan: '$p\uf8ff')
        .limit(10)
        .get();
    return s.docs.map(AppUser.fromDoc).where((u) => u.role == Role.user).take(5).toList();
  }

  /// Latest shipments of one customer.
  static Future<List<Shipment>> shipmentsOf(String customerId) async {
    final s = await _db
        .collection('shipments')
        .where('customerId', isEqualTo: customerId)
        .limit(30)
        .get();
    final l = s.docs.map(Shipment.fromDoc).toList();
    l.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return l.take(10).toList();
  }

  /// Email of a user (cached, so the same user isn't read twice).
  static Future<String> emailOf(String uid) async {
    final cached = _emailCache[uid];
    if (cached != null) return cached;
    final d = await _db.doc('users/$uid').get();
    final email = d.exists ? AppUser.fromDoc(d).email : '';
    _emailCache[uid] = email;
    return email;
  }


  static Stream<List<Invoice>> invoices() => _db
      .collection('invoices')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Invoice.fromDoc).toList());

  static Future<void> uploadInvoice({
    required String shipmentNo,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final path = 'invoices/$shipmentNo/${DateTime.now().millisecondsSinceEpoch}_$fileName';
    final ext = fileName.split('.').last.toLowerCase();
    final type = switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      _ => 'image/jpeg',
    };
    await FirebaseStorage.instance.ref(path).putData(bytes, SettableMetadata(contentType: type));
    await _db.collection('invoices').add({
      'shipmentNo': shipmentNo,
      'fileName': fileName,
      'path': path,
      'uploadedBy': _auth.currentUser!.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<String> invoiceUrl(String path) =>
      FirebaseStorage.instance.ref(path).getDownloadURL();
}

class NotificationService {
  static bool _started = false;

  static Future<void> init(String uid) async {
    if (_started) return;
    _started = true;
    final m = FirebaseMessaging.instance;
    await m.requestPermission();
    final token = await m.getToken();
    if (token != null) await _save(uid, token);
    m.onTokenRefresh.listen((t) => _save(uid, t));
    // App is open: show the notification as a SnackBar.
    FirebaseMessaging.onMessage.listen((msg) {
      final n = msg.notification;
      if (n == null) return;
      messengerKey.currentState?.showSnackBar(SnackBar(content: Text('${n.title}: ${n.body}')));
    });
  }

  static Future<void> _save(String uid, String token) =>
      _db.doc('users/$uid').update({'fcmToken': token});
}
