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

  Future<String> getCurrentUserRole() async {
    final profile = await getCurrentUserProfile();
    final role = profile['role'];
    if (role is! String) {
      throw StateError('Your account does not have a valid assigned role.');
    }
    return normalizeRole(role);
  }

  Future<String> getCurrentUserName() async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to view your profile.');
    final profile = await getCurrentUserProfile();
    final profileName = profile['name'];
    if (profileName is String && profileName.trim().isNotEmpty) {
      return profileName.trim();
    }
    final displayName = user.displayName;
    return displayName == null || displayName.trim().isEmpty
        ? 'there'
        : displayName.trim();
  }

  Future<Map<String, dynamic>> getCurrentUserProfile() async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to view your profile.');
    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    final data = snapshot.data();
    if (data == null) throw StateError('Your user profile could not be found.');
    return data;
  }

  Stream<Map<String, dynamic>> watchCurrentUserProfile() {
    final user = currentUser;
    if (user == null) {
      return Stream.error(StateError('Please sign in to view your profile.'));
    }
    return _firestore.collection('users').doc(user.uid).snapshots().map((
      snapshot,
    ) {
      final data = snapshot.data();
      if (data == null) {
        throw StateError('Your user profile could not be found.');
      }
      return data;
    });
  }

  Future<String> createAccount({
    required String name,
    required String roleId,
    required String email,
    required String password,
    required String role,
  }) async {
    final normalizedRole = normalizeRole(role);
    if (!const ['student', 'vendor', 'admin'].contains(normalizedRole)) {
      throw ArgumentError.value(role, 'role', 'Unsupported account role');
    }
    if (roleId.trim().isEmpty) {
      throw ArgumentError.value(roleId, 'roleId', 'An ID is required');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase did not return the created user.');
    }

    await user.updateDisplayName(name.trim());
    final profile = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
      'role': normalizedRole,
      'roleId': roleId.trim(),
      'settings': {'orderUpdates': true, 'offlineMode': false},
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (normalizedRole == 'student') {
      profile['rollNumber'] = roleId.trim();
    } else if (normalizedRole == 'vendor') {
      profile['vendorId'] = roleId.trim();
    } else {
      profile['adminId'] = roleId.trim();
    }
    await _firestore.collection('users').doc(user.uid).set(profile);
    return roleRoute(normalizedRole);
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
        !const ['student', 'vendor', 'admin'].contains(normalizeRole(role))) {
      throw StateError('Your account does not have a valid assigned role.');
    }
    final settings = profile.data()?['settings'];
    if (settings is Map && settings['offlineMode'] == true) {
      await _firestore.disableNetwork();
    } else {
      await _firestore.enableNetwork();
    }
    return roleRoute(normalizeRole(role));
  }

  Future<void> signOut() => _auth.signOut();

  static String normalizeRole(String role) => switch (role
      .trim()
      .toLowerCase()) {
    'vendor' => 'vendor',
    'admin' => 'admin',
    'student' => 'student',
    _ => throw ArgumentError.value(role, 'role', 'Unsupported account role'),
  };

  static String roleRoute(String role) => switch (normalizeRole(role)) {
    'vendor' => '/vendor',
    'admin' => '/admin-alerts',
    'student' => '/home',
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

  Stream<FoodItem?> watchMenuItem(String itemId) => _firestore
      .collection('menu_items')
      .doc(itemId)
      .snapshots()
      .map(
        (snapshot) => snapshot.exists && snapshot.data() != null
            ? FoodItem.fromMap(snapshot.id, snapshot.data()!)
            : null,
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
        'stockQuantity': null,
        'description': '',
      });
    }
    await batch.commit();
  }

  Future<void> addMenuItem({
    required String name,
    required int price,
    required String category,
    required bool inStock,
    required String description,
    int? stockQuantity,
  }) async {
    await _requireRole(const ['vendor']);
    if (name.trim().isEmpty || category.trim().isEmpty || price < 0) {
      throw ArgumentError('Enter a name, category, and non-negative price.');
    }
    final user = currentUser!;
    final reference = _firestore.collection('menu_items').doc();
    await reference.set({
      'name': name.trim(),
      'price': price,
      'category': category.trim(),
      'inStock': inStock && stockQuantity != 0,
      'stockQuantity': stockQuantity,
      'description': description.trim(),
      'ownerVendorId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateMenuItem({
    required String itemId,
    required int price,
    required bool inStock,
    required int? stockQuantity,
  }) async {
    final role = await getCurrentUserRole();
    if (!const ['vendor', 'admin'].contains(role)) {
      throw StateError('Your account is not permitted to manage menu items.');
    }
    if (price < 0 || (stockQuantity != null && stockQuantity < 0)) {
      throw ArgumentError('Price and stock quantity cannot be negative.');
    }
    final user = currentUser!;
    final reference = _firestore.collection('menu_items').doc(itemId);
    final item = await reference.get();
    final ownerVendorId = item.data()?['ownerVendorId'];
    if (role == 'vendor' &&
        ownerVendorId is String &&
        ownerVendorId != user.uid) {
      throw StateError('This menu item is managed by another vendor.');
    }
    await reference.update({
      'price': price,
      'inStock': inStock && (stockQuantity == null || stockQuantity > 0),
      'stockQuantity': stockQuantity,
      if (role == 'vendor' && ownerVendorId == null)
        'ownerVendorId': user.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setStock(String itemId, bool inStock) async {
    final role = await getCurrentUserRole();
    if (!const ['vendor', 'admin'].contains(role)) {
      throw StateError('Your account is not permitted to manage menu items.');
    }
    final user = currentUser!;
    final reference = _firestore.collection('menu_items').doc(itemId);
    final item = await reference.get();
    final ownerVendorId = item.data()?['ownerVendorId'];
    if (role == 'vendor' &&
        ownerVendorId is String &&
        ownerVendorId != user.uid) {
      throw StateError('This menu item is managed by another vendor.');
    }
    if (inStock) {
      final quantity = item.data()?['stockQuantity'];
      if (quantity is num && quantity <= 0) {
        throw StateError(
          'Set a positive stock quantity before making it available.',
        );
      }
    }
    await reference.update({
      'inStock': inStock,
      if (role == 'vendor' && ownerVendorId == null)
        'ownerVendorId': user.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setFavorite(String itemId, {required bool favorite}) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to save favorites.');
    await _firestore.collection('users').doc(user.uid).update({
      'favoriteItemIds': favorite
          ? FieldValue.arrayUnion([itemId])
          : FieldValue.arrayRemove([itemId]),
    });
  }

  Future<void> saveProfileSetting(String key, bool value) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to change settings.');
    await _firestore.collection('users').doc(user.uid).update({
      'settings.$key': value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setOfflineMode(bool enabled) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to change settings.');
    if (enabled) {
      await _firestore.disableNetwork();
      try {
        await _firestore.collection('users').doc(user.uid).update({
          'settings.offlineMode': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        await _firestore.enableNetwork();
        rethrow;
      }
    } else {
      await _firestore.enableNetwork();
      await _firestore.collection('users').doc(user.uid).update({
        'settings.offlineMode': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _requireRole(List<String> allowedRoles) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to continue.');
    final role = await getCurrentUserRole();
    if (!allowedRoles.contains(role)) {
      throw StateError('Your account is not permitted to manage menu items.');
    }
  }

  Stream<List<OrderModel>> getOrdersForUser(String uid) => _firestore
      .collection('orders')
      .where('userId', isEqualTo: uid)
      .snapshots()
      .map(
        (snapshot) => _sortOrders(
          snapshot.docs
              .map(
                (document) => OrderModel.fromMap(document.id, document.data()),
              )
              .toList(),
        ),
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
    return getOrdersForUser(user.uid)
        .map((orders) => orders.isEmpty ? null : orders.first);
  }

  Stream<List<OrderModel>> get allOrders => _firestore
      .collection('orders')
      .snapshots()
      .map(
        (snapshot) => _sortOrders(
          snapshot.docs
              .map(
                (document) => OrderModel.fromMap(document.id, document.data()),
              )
              .toList(),
        ),
      );

  Future<String> createOrder({
    required String itemId,
    required String itemName,
    required int itemCount,
    required String pickupTime,
    required String rollNumber,
    required String spiceLevel,
    required List<String> addOns,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Please sign in before placing an order.');
    }
    if (await getCurrentUserRole() != 'student') {
      throw StateError('Only student accounts can place orders.');
    }

    final item = await _firestore.collection('menu_items').doc(itemId).get();
    final itemData = item.data();
    if (!item.exists || itemData == null) {
      throw StateError('This menu item is no longer available.');
    }
    if (itemData['inStock'] != true) {
      throw StateError('This menu item is currently out of stock.');
    }
    final availableQuantity = itemData['stockQuantity'];
    if (availableQuantity is num && availableQuantity <= 0) {
      throw StateError('This menu item is currently out of stock.');
    }
    final currentPrice = (itemData['price'] as num?)?.toInt();
    if (currentPrice == null || currentPrice < 0) {
      throw StateError('This menu item has an invalid price.');
    }
    final vendorId = itemData['ownerVendorId'];
    if (vendorId is! String || vendorId.isEmpty) {
      throw StateError(
        'This menu item has not been assigned to a vendor yet.',
      );
    }
    final orderTotal =
        currentPrice +
        addOns
                .where((addOn) => addOn == 'Extra Cheese' || addOn == 'Drink')
                .length *
            50;
    final currentName = itemData['name'] as String? ?? itemName;
    final reference = _firestore.collection('orders').doc();
    final token = 'AUMC${reference.id.substring(0, 6).toUpperCase()}';
    await reference.set({
      'userId': user.uid,
      'itemId': itemId,
      'vendorId': vendorId,
      'itemName': currentName,
      'itemCount': itemCount,
      'itemPrice': currentPrice,
      'total': orderTotal,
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
    final role = await getCurrentUserRole();
    if (!const ['vendor', 'admin'].contains(role)) {
      throw StateError('Your account is not permitted to manage orders.');
    }
    if (!const ['Received', 'Preparing', 'Ready'].contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported order status');
    }
    if (role == 'vendor') {
      final order = await _firestore.collection('orders').doc(orderId).get();
      final assignedVendor = order.data()?['vendorId'];
      if (!order.exists ||
          assignedVendor != currentUser?.uid) {
        throw StateError('This order is not assigned to your stall.');
      }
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

  Stream<List<Map<String, dynamic>>> get vendors => _firestore
      .collection('users')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((document) => {'uid': document.id, ...document.data()})
            .where(
              (profile) =>
                  profile['role'] is String &&
                  (profile['role'] as String).trim().toLowerCase() == 'vendor',
            )
            .toList(),
      );

  Future<void> removeAlert(String alertId) async {
    await _requireRole(const ['admin']);
    await _firestore.collection('admin_alerts').doc(alertId).delete();
  }

  Future<void> sendVendorNote({
    required String alertId,
    required String note,
  }) async {
    await _requireRole(const ['admin']);
    final user = currentUser;
    await _firestore.collection('vendor_notes').add({
      'alertId': alertId,
      'note': note.trim(),
      'sentBy': user?.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static List<OrderModel> _sortOrders(List<OrderModel> orders) {
    orders.sort((a, b) {
      if (a.createdAt == null) return b.createdAt == null ? 0 : 1;
      if (b.createdAt == null) return -1;
      return b.createdAt!.compareTo(a.createdAt!);
    });
    return orders;
  }
}
