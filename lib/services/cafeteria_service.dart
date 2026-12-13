import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/admin_alert_model.dart';
import '../models/food_item.dart';
import '../models/order_model.dart';

class CafeteriaService {
  CafeteriaService._();

  static final instance = CafeteriaService._();
  static const _operationTimeout = Duration(seconds: 20);
  static const _menuItemOperationTimeout = Duration(seconds: 8);

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  late final Stream<List<FoodItem>> _menuItems =
      _withInitialSnapshotTimeout(
        _firestore.collection('menu_items').snapshots(),
      ).map((snapshot) {
        final itemsById = {for (final item in FoodItem.samples) item.id: item};
        for (final document in snapshot.docs) {
          itemsById[document.id] = FoodItem.fromMap(
            document.id,
            document.data(),
          );
        }
        return itemsById.values.toList();
      });

  Stream<T> _withInitialSnapshotTimeout<T>(Stream<T> source) =>
      Stream<T>.multi(
        (controller) {
          var hasReceivedSnapshot = false;
          var isActive = true;
          late final StreamSubscription<T> subscription;
          final timer = Timer(_operationTimeout, () {
            if (isActive && !hasReceivedSnapshot) {
              controller.addError(
                TimeoutException(
                  'Firestore did not return an initial snapshot in time.',
                  _operationTimeout,
                ),
              );
            }
          });
          subscription = source.listen(
            (snapshot) {
              hasReceivedSnapshot = true;
              timer.cancel();
              if (isActive) controller.add(snapshot);
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!hasReceivedSnapshot) {
                hasReceivedSnapshot = true;
                timer.cancel();
              }
              if (isActive) controller.addError(error, stackTrace);
            },
            onDone: () {
              isActive = false;
              timer.cancel();
              controller.close();
            },
          );
          controller.onCancel = () async {
            isActive = false;
            timer.cancel();
            await subscription.cancel();
          };
        },
        isBroadcast: source.isBroadcast,
      );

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
    final snapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .get()
        .timeout(_operationTimeout);
    final data = snapshot.data();
    if (data == null) throw StateError('Your user profile could not be found.');
    return data;
  }

  Stream<Map<String, dynamic>> watchCurrentUserProfile() {
    final user = currentUser;
    if (user == null) {
      return Stream.error(StateError('Please sign in to view your profile.'));
    }
    return _withInitialSnapshotTimeout(
      _firestore.collection('users').doc(user.uid).snapshots(),
    ).map((snapshot) {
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
    if (normalizedRole != 'student') {
      throw ArgumentError.value(
        role,
        'role',
        'Vendor and admin accounts must be provisioned by an administrator.',
      );
    }
    if (roleId.trim().isEmpty) {
      throw ArgumentError.value(roleId, 'roleId', 'An ID is required');
    }

    final credential = await _auth
        .createUserWithEmailAndPassword(email: email.trim(), password: password)
        .timeout(_operationTimeout);
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase did not return the created user.');
    }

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
    try {
      await user.updateDisplayName(name.trim()).timeout(_operationTimeout);
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(profile)
          .timeout(_operationTimeout);
    } catch (error) {
      try {
        await user.delete().timeout(_operationTimeout);
      } catch (cleanupError) {
        try {
          await _auth.signOut().timeout(_operationTimeout);
        } catch (signOutError) {
          throw StateError(
            'Account setup failed: ${friendlyError(error)} '
            'Account cleanup also failed: ${friendlyError(cleanupError)} '
            'Sign out failed: ${friendlyError(signOutError)}',
          );
        }
        throw StateError(
          'Account setup failed: ${friendlyError(error)} '
          'The new account could not be removed: '
          '${friendlyError(cleanupError)} Sign in again after the profile issue is resolved.',
        );
      }
      throw StateError(
        'Account setup failed and the new account was removed: '
        '${friendlyError(error)}',
      );
    }
    return roleRoute(normalizedRole);
  }

  Future<String> signIn({
    required String email,
    required String password,
    required String expectedRole,
  }) async {
    final credential = await _auth
        .signInWithEmailAndPassword(email: email.trim(), password: password)
        .timeout(_operationTimeout);
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase did not return the signed-in user.');
    }

    try {
      await _firestore.enableNetwork().timeout(_operationTimeout);
      final profile = await _firestore
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(_operationTimeout);
      final role = profile.data()?['role'];
      if (role is! String ||
          !const ['student', 'vendor', 'admin'].contains(normalizeRole(role))) {
        throw StateError('Your account does not have a valid assigned role.');
      }
      final normalizedRole = normalizeRole(role);
      if (normalizedRole != normalizeRole(expectedRole)) {
        throw StateError(
          'This account is registered as ${normalizedRole[0].toUpperCase()}'
          '${normalizedRole.substring(1)}. Select that account type and try again.',
        );
      }
      final settings = profile.data()?['settings'];
      if (settings is Map && settings['offlineMode'] == true) {
        await _firestore.disableNetwork().timeout(_operationTimeout);
      }
      return roleRoute(normalizedRole);
    } catch (error) {
      if (_auth.currentUser?.uid == user.uid) {
        try {
          await _auth.signOut().timeout(_operationTimeout);
        } catch (signOutError) {
          throw StateError(
            'Unable to verify your account: ${friendlyError(error)} '
            'Signing out also failed: ${friendlyError(signOutError)}',
          );
        }
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _firestore.enableNetwork().timeout(_operationTimeout);
    await _auth.signOut().timeout(_operationTimeout);
  }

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

  static int calculateOrderTotal({
    required int unitPrice,
    required int itemCount,
    required List<String> addOns,
  }) {
    if (unitPrice < 0 || itemCount < 1 || itemCount > 99) {
      throw ArgumentError('Enter a valid item price and quantity.');
    }
    if (addOns.any(
      (addOn) => addOn != 'Extra Cheese' && addOn != 'Drink',
    )) {
      throw ArgumentError.value(addOns, 'addOns', 'Unsupported order add-on.');
    }
    return (unitPrice + addOns.length * 50) * itemCount;
  }

  Stream<List<FoodItem>> get menuItems => _menuItems;

  Stream<FoodItem?> watchMenuItem(String itemId) => _withInitialSnapshotTimeout(
    _firestore.collection('menu_items').doc(itemId).snapshots(),
  )
      .map(
        (snapshot) => snapshot.exists && snapshot.data() != null
            ? FoodItem.fromMap(snapshot.id, snapshot.data()!)
            : null,
      );

  Future<void> seedMenuIfEmpty() async {
    final role = await getCurrentUserRole();
    if (!const ['vendor', 'admin'].contains(role)) return;
    final collection = _firestore.collection('menu_items');
    final currentItems = await collection.get().timeout(_operationTimeout);
    final existingIds = currentItems.docs
        .map((document) => document.id)
        .toSet();
    final missingItems = FoodItem.samples
        .where((item) => !existingIds.contains(item.id))
        .toList();
    if (missingItems.isEmpty) return;

    final batch = _firestore.batch();
    for (final item in missingItems) {
      batch.set(collection.doc(item.id), {
        'name': item.name,
        'price': item.price,
        'category': item.category,
        'inStock': true,
        'stockQuantity': 10,
        'description': '',
        'imageUrl':
            item.imageUrl ?? FoodItem.defaultImageFor(item.name, item.category),
        'isDeal': item.isDeal,
        if (role == 'vendor') 'ownerVendorId': currentUser!.uid,
      });
    }
    await batch.commit().timeout(_operationTimeout);
  }

  Future<bool> addMenuItem({
    required String name,
    required int price,
    required String category,
    required bool inStock,
    required String description,
    bool isDeal = false,
    String? imageUrl,
    int? stockQuantity,
    Uint8List? imageBytes,
    String? imageMimeType,
  }) async {
    await _requireRole(const ['vendor']).timeout(_menuItemOperationTimeout);
    if (name.trim().isEmpty || category.trim().isEmpty || price < 0) {
      throw ArgumentError('Enter a name, category, and non-negative price.');
    }
    final user = currentUser!;
    final reference = _firestore.collection('menu_items').doc();
    var resolvedImageUrl = imageUrl?.trim();
    var imageUploaded = false;
    if (imageBytes != null) {
      try {
        resolvedImageUrl = await _uploadMenuImage(
          itemId: reference.id,
          userId: user.uid,
          bytes: imageBytes,
          mimeType: imageMimeType,
        );
        imageUploaded = true;
      } catch (_) {
        resolvedImageUrl = FoodItem.defaultImageFor(name, category);
      }
    }
    if (resolvedImageUrl == null || resolvedImageUrl.isEmpty) {
      resolvedImageUrl = FoodItem.defaultImageFor(name, category);
    }
    await reference
        .set({
          'name': name.trim(),
          'price': price,
          'category': category.trim(),
          'inStock': inStock && stockQuantity != 0,
          'stockQuantity': stockQuantity,
          'description': description.trim(),
          'imageUrl': resolvedImageUrl,
          'isDeal': isDeal,
          'ownerVendorId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_menuItemOperationTimeout);
    return imageUploaded;
  }

  Future<bool> updateMenuItem({
    required String itemId,
    required String name,
    required String category,
    required String description,
    required int price,
    required bool inStock,
    required int? stockQuantity,
    bool isDeal = false,
    String? imageUrl,
    Uint8List? imageBytes,
    String? imageMimeType,
  }) async {
    final role = await getCurrentUserRole().timeout(_menuItemOperationTimeout);
    if (!const ['vendor', 'admin'].contains(role)) {
      throw StateError('Your account is not permitted to manage menu items.');
    }
    if (name.trim().isEmpty ||
        category.trim().isEmpty ||
        price < 0 ||
        (stockQuantity != null && stockQuantity < 0)) {
      throw ArgumentError(
        'Enter a name, category, and non-negative price and stock quantity.',
      );
    }
    final user = currentUser!;
    final reference = _firestore.collection('menu_items').doc(itemId);
    final item = await reference.get().timeout(_menuItemOperationTimeout);
    if (!item.exists) throw StateError('This menu item no longer exists.');
    final ownerVendorId = item.data()?['ownerVendorId'];
    if (role == 'vendor' &&
        ownerVendorId is String &&
        ownerVendorId != user.uid) {
      throw StateError('This menu item is managed by another vendor.');
    }
    var resolvedImageUrl = imageUrl?.trim();
    var imageUploaded = false;
    if (imageBytes != null) {
      try {
        resolvedImageUrl = await _uploadMenuImage(
          itemId: itemId,
          userId: user.uid,
          bytes: imageBytes,
          mimeType: imageMimeType,
        );
        imageUploaded = true;
      } catch (_) {
        resolvedImageUrl = FoodItem.defaultImageFor(name, category);
      }
    }
    if (resolvedImageUrl == null || resolvedImageUrl.isEmpty) {
      resolvedImageUrl = FoodItem.defaultImageFor(name, category);
    }
    await reference
        .update({
          'name': name.trim(),
          'category': category.trim(),
          'description': description.trim(),
          'price': price,
          'inStock': inStock && (stockQuantity == null || stockQuantity > 0),
          'stockQuantity': stockQuantity,
          'imageUrl': resolvedImageUrl,
          'isDeal': isDeal,
          if (role == 'vendor' && ownerVendorId == null)
            'ownerVendorId': user.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_menuItemOperationTimeout);
    return imageUploaded;
  }

  Future<String> _uploadMenuImage({
    required String itemId,
    required String userId,
    required Uint8List bytes,
    required String? mimeType,
  }) async {
    if (bytes.isEmpty) throw ArgumentError('The selected image is empty.');
    if (bytes.length > 5 * 1024 * 1024) {
      throw ArgumentError('Choose an image smaller than 5 MB.');
    }
    final contentType = switch (mimeType) {
      'image/png' => 'image/png',
      'image/webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final extension = switch (contentType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final reference = _storage.ref().child(
      'menu-items/$userId/$itemId/${DateTime.now().microsecondsSinceEpoch}.$extension',
    );
    final upload = reference.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    try {
      final result = await upload.timeout(_menuItemOperationTimeout);
      final downloadUrl = await result.ref
          .getDownloadURL()
          .timeout(_menuItemOperationTimeout);
      return downloadUrl;
    } on TimeoutException {
      unawaited(upload.cancel());
      rethrow;
    }
  }

  Future<void> setStock(String itemId, bool inStock) async {
    final role = await getCurrentUserRole().timeout(_operationTimeout);
    if (!const ['vendor', 'admin'].contains(role)) {
      throw StateError('Your account is not permitted to manage menu items.');
    }
    final user = currentUser!;
    final reference = _firestore.collection('menu_items').doc(itemId);
    final item = await reference.get().timeout(_operationTimeout);
    if (!item.exists) throw StateError('This menu item no longer exists.');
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
    await reference
        .update({
          'inStock': inStock,
          if (role == 'vendor' && ownerVendorId == null)
            'ownerVendorId': user.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
  }

  Future<void> setStockQuantity(String itemId, int quantity) async {
    if (quantity < 0) {
      throw ArgumentError('Stock quantity cannot be negative.');
    }
    final role = await getCurrentUserRole();
    if (!const ['vendor', 'admin'].contains(role)) {
      throw StateError('Your account is not permitted to manage menu items.');
    }
    final user = currentUser!;
    final reference = _firestore.collection('menu_items').doc(itemId);
    final item = await reference.get().timeout(_operationTimeout);
    if (!item.exists) throw StateError('This menu item no longer exists.');
    final ownerVendorId = item.data()?['ownerVendorId'];
    if (role == 'vendor' &&
        ownerVendorId is String &&
        ownerVendorId != user.uid) {
      throw StateError('This menu item is managed by another vendor.');
    }
    await reference
        .update({
          'stockQuantity': quantity,
          'inStock': quantity > 0,
          if (role == 'vendor' && ownerVendorId == null)
            'ownerVendorId': user.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
  }

  Future<void> setFavorite(String itemId, {required bool favorite}) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to save favorites.');
    await _firestore
        .collection('users')
        .doc(user.uid)
        .update({
          'favoriteItemIds': favorite
              ? FieldValue.arrayUnion([itemId])
              : FieldValue.arrayRemove([itemId]),
        })
        .timeout(_operationTimeout);
  }

  Future<void> saveProfileSetting(String key, bool value) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to change settings.');
    await _firestore
        .collection('users')
        .doc(user.uid)
        .update({
          'settings.$key': value,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
  }

  Stream<List<Map<String, dynamic>>> get currentUserNotifications {
    final user = currentUser;
    if (user == null) {
      return Stream.error(
        StateError('Please sign in to view your notifications.'),
      );
    }
    return _withInitialSnapshotTimeout(
      _firestore
          .collection('notifications')
          .where('userId', isEqualTo: user.uid)
          .snapshots(),
    )
        .map(
          (snapshot) => snapshot.docs
              .map((document) => {'id': document.id, ...document.data()})
              .toList(),
        );
  }

  Future<void> markNotificationRead(String notificationId) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Please sign in to update notifications.');
    }
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
  }

  Future<void> markGeneratedNotificationsRead(
    List<String> notificationIds,
  ) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Please sign in to update notifications.');
    }
    if (notificationIds.isEmpty) return;
    await _firestore
        .collection('users')
        .doc(user.uid)
        .update({
          'readNotificationIds': FieldValue.arrayUnion(notificationIds),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
  }

  Future<void> markAllNotificationsRead({
    required List<String> firestoreIds,
    required List<String> generatedIds,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Please sign in to update notifications.');
    }
    final batch = _firestore.batch();
    for (final id in firestoreIds) {
      batch.update(_firestore.collection('notifications').doc(id), {
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    }
    if (generatedIds.isNotEmpty) {
      batch.update(_firestore.collection('users').doc(user.uid), {
        'readNotificationIds': FieldValue.arrayUnion(generatedIds),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    if (firestoreIds.isNotEmpty || generatedIds.isNotEmpty) {
      await batch.commit().timeout(_operationTimeout);
    }
  }

  Future<void> setOfflineMode(bool enabled) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to change settings.');
    if (enabled) {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .update({
            'settings.offlineMode': true,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(_operationTimeout);
      await _firestore.disableNetwork().timeout(_operationTimeout);
    } else {
      await _firestore.enableNetwork().timeout(_operationTimeout);
      await _firestore
          .collection('users')
          .doc(user.uid)
          .update({
            'settings.offlineMode': false,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(_operationTimeout);
    }
  }

  Future<void> _requireRole(List<String> allowedRoles) async {
    final user = currentUser;
    if (user == null) throw StateError('Please sign in to continue.');
    final role = await getCurrentUserRole().timeout(_operationTimeout);
    if (!allowedRoles.contains(role)) {
      throw StateError('Your account is not permitted to manage menu items.');
    }
  }

  Stream<List<OrderModel>> getOrdersForUser(String uid) =>
      _withInitialSnapshotTimeout(
        _firestore.collection('orders').where('userId', isEqualTo: uid).snapshots(),
      )
      .map(
        (snapshot) => _sortOrders(
          snapshot.docs
              .map(
                (document) => OrderModel.fromMap(document.id, document.data()),
              )
              .toList(),
        ),
      );

  Stream<OrderModel?> watchOrder(String orderId) => _withInitialSnapshotTimeout(
    _firestore.collection('orders').doc(orderId).snapshots(),
  )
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

  String newOrderId() => _firestore.collection('orders').doc().id;

  Stream<List<OrderModel>> get allOrders {
    final user = currentUser;
    if (user == null) {
      return Stream.error(StateError('Please sign in to view orders.'));
    }
    return Stream.fromFuture(getCurrentUserRole()).asyncExpand((role) {
      final query = _firestore.collection('orders');
      final snapshots = switch (role) {
        'vendor' => _withInitialSnapshotTimeout(
          query.where('vendorId', isEqualTo: user.uid).snapshots(),
        ),
        'admin' => _withInitialSnapshotTimeout(query.snapshots()),
        _ => _withInitialSnapshotTimeout(
          query.where('userId', isEqualTo: user.uid).snapshots(),
        ),
      };
      return snapshots.map(
        (snapshot) => _sortOrders(
          snapshot.docs
              .map(
                (document) => OrderModel.fromMap(document.id, document.data()),
              )
              .toList(),
        ),
      );
    });
  }

  Future<String> createOrder({
    required String itemId,
    required String itemName,
    required int itemCount,
    required String pickupTime,
    required String rollNumber,
    required String spiceLevel,
    required List<String> addOns,
    String paymentMethod = 'Cash',
    String? orderId,
    int? expectedTotal,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Please sign in before placing an order.');
    }
    if (await getCurrentUserRole().timeout(_operationTimeout) != 'student') {
      throw StateError('Only student accounts can place orders.');
    }
    if (itemCount < 1 || itemCount > 99) {
      throw ArgumentError.value(
        itemCount,
        'itemCount',
        'Order quantity must be between 1 and 99.',
      );
    }
    if (!const ['Cash', 'JazzCash', 'Bank'].contains(paymentMethod)) {
      throw ArgumentError.value(
        paymentMethod,
        'paymentMethod',
        'Unsupported payment method',
      );
    }
    final item = await _firestore
        .collection('menu_items')
        .doc(itemId)
        .get()
        .timeout(_operationTimeout);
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
    if (availableQuantity is num && itemCount > availableQuantity) {
      throw StateError(
        'The requested quantity exceeds the available stock.',
      );
    }
    final currentPrice = (itemData['price'] as num?)?.toInt();
    if (currentPrice == null || currentPrice < 0) {
      throw StateError('This menu item has an invalid price.');
    }
    final vendorId = itemData['ownerVendorId'];
    if (vendorId is! String || vendorId.isEmpty) {
      throw StateError('This menu item has not been assigned to a vendor yet.');
    }
    final orderTotal = calculateOrderTotal(
      unitPrice: currentPrice,
      itemCount: itemCount,
      addOns: addOns,
    );
    if (expectedTotal != null && orderTotal != expectedTotal) {
      throw StateError(
        'The menu price changed. Review your order before paying again.',
      );
    }
    final currentName = itemData['name'] as String? ?? itemName;
    final reference = orderId == null
        ? _firestore.collection('orders').doc()
        : _firestore.collection('orders').doc(orderId);
    if (orderId != null) {
      final existing = await reference.get().timeout(_operationTimeout);
      if (existing.exists) {
        final data = existing.data();
        if (data?['userId'] != user.uid ||
            data?['itemId'] != itemId ||
            data?['total'] != orderTotal) {
          throw StateError('This order ID is already in use.');
        }
        if (data?['paymentStatus'] != 'Paid') {
          await reference
              .update({
                'paymentMethod': paymentMethod,
                'paymentStatus': 'Pending',
                'transactionId': null,
                'paidAt': null,
                'status': paymentMethod == 'Cash'
                    ? 'Received'
                    : 'Payment Pending',
                'updatedAt': FieldValue.serverTimestamp(),
              })
              .timeout(_operationTimeout);
        }
        return reference.id;
      }
    }
    final token = 'AUMC${reference.id.substring(0, 6).toUpperCase()}';
    await reference
        .set({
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
          'status': paymentMethod == 'Cash' ? 'Received' : 'Payment Pending',
          'paymentMethod': paymentMethod,
          'paymentStatus': 'Pending',
          'transactionId': null,
          'paidAt': null,
          'token': token,
          'createdAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
    return reference.id;
  }

  Future<void> updateOrderPayment({
    required String orderId,
    required String paymentMethod,
    required String paymentStatus,
    String? transactionId,
  }) async {
    final user = currentUser;
    if (user == null ||
        await getCurrentUserRole().timeout(_operationTimeout) != 'student') {
      throw StateError('Only signed-in students can update order payments.');
    }
    if (!const ['Cash', 'JazzCash', 'Bank'].contains(paymentMethod)) {
      throw ArgumentError.value(
        paymentMethod,
        'paymentMethod',
        'Unsupported payment method',
      );
    }
    if (!const ['Paid', 'Pending'].contains(paymentStatus)) {
      throw ArgumentError.value(
        paymentStatus,
        'paymentStatus',
        'Unsupported payment status',
      );
    }
    if (paymentStatus == 'Paid' &&
        (transactionId == null || transactionId.trim().isEmpty)) {
      throw ArgumentError.value(
        transactionId,
        'transactionId',
        'A transaction ID is required for paid orders',
      );
    }
    if (paymentStatus == 'Paid' && paymentMethod == 'Cash') {
      throw ArgumentError.value(
        paymentMethod,
        'paymentMethod',
        'Cash payments are marked paid at pickup.',
      );
    }

    final reference = _firestore.collection('orders').doc(orderId);
    final snapshot = await reference.get().timeout(_operationTimeout);
    if (!snapshot.exists || snapshot.data()?['userId'] != user.uid) {
      throw StateError('This order is not available for your account.');
    }
    await reference
        .update({
          'paymentMethod': paymentMethod,
          'paymentStatus': paymentStatus,
          'transactionId': paymentStatus == 'Paid' ? transactionId : null,
          'paidAt': paymentStatus == 'Paid'
              ? FieldValue.serverTimestamp()
              : null,
          'status': paymentStatus == 'Paid' || paymentMethod == 'Cash'
              ? 'Received'
              : 'Payment Pending',
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    final role = await getCurrentUserRole().timeout(_operationTimeout);
    if (!const ['vendor', 'admin'].contains(role)) {
      throw StateError('Your account is not permitted to manage orders.');
    }
    if (!const ['Received', 'Preparing', 'Ready', 'Completed'].contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported order status');
    }
    if (role == 'vendor') {
      final order = await _firestore
          .collection('orders')
          .doc(orderId)
          .get()
          .timeout(_operationTimeout);
      final assignedVendor = order.data()?['vendorId'];
      if (!order.exists || assignedVendor != currentUser?.uid) {
        throw StateError('This order is not assigned to your stall.');
      }
      final currentStatus = order.data()?['status'];
      final nextStatus = switch (currentStatus) {
        'Received' => 'Preparing',
        'Preparing' => 'Ready',
        'Ready' => 'Completed',
        _ => null,
      };
      if (status != nextStatus) {
        throw StateError('This order cannot move to that status.');
      }
    }
    await _firestore
        .collection('orders')
        .doc(orderId)
        .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()})
        .timeout(_operationTimeout);
  }

  Stream<List<AdminAlertModel>> get adminAlerts =>
      _withInitialSnapshotTimeout(
        _firestore.collection('admin_alerts').snapshots(),
      )
      .map(
        (snapshot) => snapshot.docs
            .map(
              (document) =>
                  AdminAlertModel.fromMap(document.id, document.data()),
            )
            .toList(),
      );

  Stream<List<Map<String, dynamic>>> get vendors =>
      _withInitialSnapshotTimeout(_firestore.collection('users').snapshots())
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

  static String friendlyError(Object error) {
    if (error is TimeoutException) {
      return 'The request timed out. Check your connection and try again.';
    }
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'The email or password is incorrect.',
        'email-already-in-use' => 'An account already exists for this email.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-email' => 'Enter a valid email address.',
        'network-request-failed' =>
          'Unable to connect. Check your internet connection and try again.',
        _ => error.message ?? 'Authentication failed. Please try again.',
      };
    }
    if (error is FirebaseException &&
        const ['permission-denied', 'unauthorized'].contains(error.code)) {
      return 'Your account does not have permission to access this data. Ask a Firebase administrator to review and deploy firestore.rules for airianscafe-f16cd.';
    }
    return error.toString();
  }

  Future<void> removeAlert(String alertId) async {
    await _requireRole(const ['admin']).timeout(_operationTimeout);
    await _firestore
        .collection('admin_alerts')
        .doc(alertId)
        .delete()
        .timeout(_operationTimeout);
  }

  Future<void> sendVendorNote({
    required String alertId,
    required String note,
  }) async {
    await _requireRole(const ['admin']).timeout(_operationTimeout);
    final user = currentUser;
    await _firestore
        .collection('vendor_notes')
        .add({
          'alertId': alertId,
          'note': note.trim(),
          'sentBy': user?.uid,
          'createdAt': FieldValue.serverTimestamp(),
        })
        .timeout(_operationTimeout);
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
