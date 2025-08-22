import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../data/models/order.dart';
import '../../../data/models/cart_item.dart';
import '../../../data/services/user_service.dart';
import '../../../data/services/product_service.dart';

class OrderController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<OrderModel> _orders = [];
  bool _isLoading = false;

  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;

  Future<void> loadUserOrders() async {
    try {
      _isLoading = true;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) return;

      final snapshot = await _firestore
          .collection('orders')
          .where('userId', isEqualTo: user.uid)
          .orderBy('orderDate', descending: true)
          .get();

      _orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
          .toList();

    } catch (e) {
      print('Error loading orders: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createOrder({
    required List<CartItem> items,
    required String shippingAddress,
    required String phoneNumber,
    required double subtotal,
    required double shipping,
    required double tax,
    required double total,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      // Fetch user's full name from Firestore
      String userName = 'Unknown User';
      try {
        final userData = await UserService.getUserById(user.uid);
        if (userData != null) {
          String firstName = userData['firstName'] ?? '';
          String lastName = userData['lastName'] ?? '';

          if (firstName.isNotEmpty || lastName.isNotEmpty) {
            userName = '$firstName $lastName'.trim();
          } else if (userData['displayName'] != null && userData['displayName'].isNotEmpty) {
            userName = userData['displayName'];
          } else if (user.displayName != null && user.displayName!.isNotEmpty) {
            userName = user.displayName!;
          } else {
            // Fallback to email username part
            userName = user.email?.split('@').first ?? 'Unknown User';
          }
        } else {
          // If no user document exists, use Firebase Auth displayName or email
          userName = user.displayName ?? user.email?.split('@').first ?? 'Unknown User';
        }
      } catch (e) {
        print('Error fetching user data for order: $e');
        // Fallback to Firebase Auth data
        userName = user.displayName ?? user.email?.split('@').first ?? 'Unknown User';
      }

      final orderItems = items.map((item) => OrderItem(
        productId: item.productId,
        productName: item.productName,
        productImage: item.productImage,
        price: item.price,
        quantity: item.quantity,
      )).toList();

      final order = OrderModel(
        id: '',
        userId: user.uid,
        userEmail: user.email ?? '',
        userName: userName,
        items: orderItems,
        subtotal: subtotal,
        shipping: shipping,
        tax: tax,
        total: total,
        status: OrderStatus.pending,
        shippingAddress: shippingAddress,
        phoneNumber: phoneNumber,
        orderDate: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('orders')
          .add(order.toMap());

      // Add the order to local list with proper ID
      final createdOrder = order.copyWith();
      _orders.insert(0, OrderModel(
        id: docRef.id,
        userId: createdOrder.userId,
        userEmail: createdOrder.userEmail,
        userName: createdOrder.userName,
        items: createdOrder.items,
        subtotal: createdOrder.subtotal,
        shipping: createdOrder.shipping,
        tax: createdOrder.tax,
        total: createdOrder.total,
        status: createdOrder.status,
        shippingAddress: createdOrder.shippingAddress,
        phoneNumber: createdOrder.phoneNumber,
        orderDate: createdOrder.orderDate,
      ));

      // Update product stock quantities for each ordered item
      for (var item in items) {
        // Get current product to check stock
        final product = await ProductService.getProductById(item.productId);
        if (product != null) {
          // Calculate new stock quantity
          int newStock = product.stockQuantity - item.quantity;
          // Ensure stock doesn't go negative
          newStock = newStock < 0 ? 0 : newStock;
          // Update the product stock in the database
          await ProductService.updateProductStock(item.productId, newStock);
        }
      }

      notifyListeners();

      return docRef.id;

    } catch (e) {
      print('Error creating order: $e');
      return null;
    }
  }

  Future<OrderModel?> getOrderById(String orderId) async {
    try {
      final doc = await _firestore
          .collection('orders')
          .doc(orderId)
          .get();

      if (doc.exists) {
        return OrderModel.fromMap(doc.data()!, doc.id);
      }

      return null;
    } catch (e) {
      print('Error loading order: $e');
      return null;
    }
  }

  List<OrderModel> getOrdersByStatus(OrderStatus status) {
    return _orders.where((order) => order.status == status).toList();
  }

  int getTotalOrdersCount() => _orders.length;

  double getTotalSpent() {
    return _orders
        .where((order) => order.status != OrderStatus.cancelled)
        .fold(0.0, (sum, order) => sum + order.total);
  }
}
