import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/admin_alert_model.dart';
import '../models/food_item.dart';
import '../models/order_model.dart';

class CafeteriaService {
  CafeteriaService._();

  static final instance = CafeteriaService._();

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Future<Map<String, dynamic>> getCurrentUserProfile() async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to view your profile.');
    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    final data = snapshot.data();
    if (data == null) throw StateError('Your user profile could not be found.');
    return data;
  }

  Future<String> createAccount({
    required String name,
    required String rollNumber,
    required String email,
    required String password,
    required String role,
  }) async {
    if (!const ['Student', 'Vendor', 'Admin'].contains(role)) {
      throw ArgumentError.value(role, 'role', 'Unsupported account role');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase did not return the created user.');
    }

    await _firestore.collection('users').doc(user.uid).set({
      'name': name.trim(),
      'rollNumber': rollNumber.trim(),
      'email': email.trim(),
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return roleRoute(role);
  }

  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase did not return the signed-in user.');
    }

    final profile = await _firestore.collection('users').doc(user.uid).get();
    final role = profile.data()?['role'];
    if (role is! String ||
        !const ['Student', 'Vendor', 'Admin'].contains(role)) {
      throw StateError('Your account does not have a valid assigned role.');
    }
    return roleRoute(role);
  }

  Future<void> signOut() => _auth.signOut();

  static String roleRoute(String role) => switch (role) {
    'Vendor' => '/vendor',
    'Admin' => '/admin-alerts',
    'Student' => '/home',
    _ => throw ArgumentError.value(role, 'role', 'Unsupported account role'),
  };

  Stream<List<FoodItem>> get menuItems => _firestore
      .collection('menu_items')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((document) => FoodItem.fromMap(document.id, document.data()))
            .toList(),
      );

  Future<void> seedMenuIfEmpty() async {
    final collection = _firestore.collection('menu_items');
    final currentItems = await collection.limit(1).get();
    if (currentItems.docs.isNotEmpty) return;

    final batch = _firestore.batch();
    for (final item in FoodItem.samples) {
      batch.set(collection.doc(item.id), {
        'name': item.name,
        'price': item.price,
        'category': item.category,
        'inStock': true,
      });
    }
    await batch.commit();
  }

  Future<void> setStock(String itemId, bool inStock) => _firestore
      .collection('menu_items')
      .doc(itemId)
      .update({'inStock': inStock});

  Stream<List<OrderModel>> getOrdersForUser(String uid) => _firestore
      .collection('orders')
      .where('userId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((document) => OrderModel.fromMap(document.id, document.data()))
            .toList(),
      );

  Stream<OrderModel?> watchOrder(String orderId) => _firestore
      .collection('orders')
      .doc(orderId)
      .snapshots()
      .map(
        (snapshot) => snapshot.exists && snapshot.data() != null
            ? OrderModel.fromMap(snapshot.id, snapshot.data()!)
            : null,
      );

  Stream<OrderModel?> watchLatestOrderForCurrentUser() {
    final user = currentUser;
    if (user == null) {
      return Stream.error(StateError('Please sign in to track your orders.'));
    }
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.isEmpty
              ? null
              : OrderModel.fromMap(
                  snapshot.docs.first.id,
                  snapshot.docs.first.data(),
                ),
        );
  }

  Stream<List<OrderModel>> get allOrders => _firestore
      .collection('orders')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((document) => OrderModel.fromMap(document.id, document.data()))
            .toList(),
      );

  Future<String> createOrder({
    required String itemName,
    required int itemCount,
    required int total,
    required String pickupTime,
    required String rollNumber,
    required String spiceLevel,
    required List<String> addOns,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Please sign in before placing an order.');
    }

    final reference = _firestore.collection('orders').doc();
    final token = 'AUMC${reference.id.substring(0, 6).toUpperCase()}';
    await reference.set({
      'userId': user.uid,
      'itemName': itemName,
      'itemCount': itemCount,
      'total': total,
      'pickupTime': pickupTime,
      'rollNumber': rollNumber.trim(),
      'spiceLevel': spiceLevel,
      'addOns': addOns,
      'status': 'Received',
      'token': token,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return reference.id;
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    if (!const ['Received', 'Preparing', 'Ready'].contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported order status');
    }
    await _firestore.collection('orders').doc(orderId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<AdminAlertModel>> get adminAlerts => _firestore
      .collection('admin_alerts')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(
              (document) =>
                  AdminAlertModel.fromMap(document.id, document.data()),
            )
            .toList(),
      );

  Future<void> removeAlert(String alertId) =>
      _firestore.collection('admin_alerts').doc(alertId).delete();

  Future<void> sendVendorNote({
    required String alertId,
    required String note,
  }) async {
    final user = currentUser;
    await _firestore.collection('vendor_notes').add({
      'alertId': alertId,
      'note': note.trim(),
      'sentBy': user?.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
