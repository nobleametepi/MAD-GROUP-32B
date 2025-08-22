import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order.dart';

class OrderService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'orders';

  // Get all orders
  static Stream<List<OrderModel>> getAllOrders() {
    return _firestore
        .collection(_collection)
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get orders by status
  static Stream<List<OrderModel>> getOrdersByStatus(OrderStatus status) {
    return _firestore
        .collection(_collection)
        .where('status', isEqualTo: status.name)
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get orders by user
  static Stream<List<OrderModel>> getOrdersByUser(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .orderBy('orderDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get recent orders (last 30 days)
  static Stream<List<OrderModel>> getRecentOrders({int limit = 50}) {
    DateTime thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

    return _firestore
        .collection(_collection)
        .where('orderDate', isGreaterThanOrEqualTo: thirtyDaysAgo)
        .orderBy('orderDate', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get order by ID
  static Future<OrderModel?> getOrderById(String id) async {
    try {
      DocumentSnapshot doc = await _firestore.collection(_collection).doc(id).get();
      if (doc.exists) {
        return OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      throw 'Error fetching order: $e';
    }
  }

  // Get orders by date range for analytics
  static Future<List<OrderModel>> getOrdersByDateRange(DateTime start, DateTime end) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('orderDate', isGreaterThanOrEqualTo: start)
        .where('orderDate', isLessThanOrEqualTo: end)
        .get();
    return snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Get orders for a user before a certain date for analytics
  static Future<List<OrderModel>> getOrdersByUserBeforeDate(String userId, DateTime date) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .where('orderDate', isLessThan: date)
        .limit(1)
        .get();
    return snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Update order status
  static Future<void> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
    String? trackingNumber,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        'status': newStatus.name,
      };

      // Set appropriate timestamp based on status
      switch (newStatus) {
        case OrderStatus.shipped:
          updateData['shippedDate'] = FieldValue.serverTimestamp();
          if (trackingNumber != null) {
            updateData['trackingNumber'] = trackingNumber;
          }
          break;
        case OrderStatus.delivered:
          updateData['deliveredDate'] = FieldValue.serverTimestamp();
          break;
        default:
          break;
      }

      await _firestore.collection(_collection).doc(orderId).update(updateData);
    } catch (e) {
      throw 'Error updating order status: $e';
    }
  }

  // Create new order
  static Future<String> createOrder(OrderModel order) async {
    try {
      DocumentReference docRef = await _firestore.collection(_collection).add(order.toMap());
      return docRef.id;
    } catch (e) {
      throw 'Error creating order: $e';
    }
  }

  // Cancel order
  static Future<void> cancelOrder(String orderId) async {
    try {
      await _firestore.collection(_collection).doc(orderId).update({
        'status': OrderStatus.cancelled.name,
      });
    } catch (e) {
      throw 'Error cancelling order: $e';
    }
  }

  // Get orders analytics
  static Future<Map<String, dynamic>> getOrdersAnalytics() async {
    try {
      DateTime now = DateTime.now();
      DateTime startOfMonth = DateTime(now.year, now.month, 1);
      DateTime startOfLastMonth = DateTime(now.year, now.month - 1, 1);
      DateTime endOfLastMonth = DateTime(now.year, now.month, 0);

      // Current month orders
      QuerySnapshot currentMonthSnapshot = await _firestore
          .collection(_collection)
          .where('orderDate', isGreaterThanOrEqualTo: startOfMonth)
          .get();

      // Last month orders
      QuerySnapshot lastMonthSnapshot = await _firestore
          .collection(_collection)
          .where('orderDate', isGreaterThanOrEqualTo: startOfLastMonth)
          .where('orderDate', isLessThanOrEqualTo: endOfLastMonth)
          .get();

      // Calculate metrics
      List<OrderModel> currentMonthOrders = currentMonthSnapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      List<OrderModel> lastMonthOrders = lastMonthSnapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      double currentMonthRevenue = currentMonthOrders.fold(0.0, (sum, order) => sum + order.total);
      double lastMonthRevenue = lastMonthOrders.fold(0.0, (sum, order) => sum + order.total);

      double revenueGrowth = lastMonthRevenue > 0
          ? ((currentMonthRevenue - lastMonthRevenue) / lastMonthRevenue) * 100
          : 0.0;

      double orderGrowth = lastMonthOrders.length > 0
          ? ((currentMonthOrders.length - lastMonthOrders.length) / lastMonthOrders.length) * 100
          : 0.0;

      return {
        'currentMonthRevenue': currentMonthRevenue,
        'currentMonthOrders': currentMonthOrders.length,
        'lastMonthRevenue': lastMonthRevenue,
        'lastMonthOrders': lastMonthOrders.length,
        'revenueGrowth': revenueGrowth,
        'orderGrowth': orderGrowth,
      };
    } catch (e) {
      return {
        'currentMonthRevenue': 0.0,
        'currentMonthOrders': 0,
        'lastMonthRevenue': 0.0,
        'lastMonthOrders': 0,
        'revenueGrowth': 0.0,
        'orderGrowth': 0.0,
      };
    }
  }

  // Get total orders count
  static Future<int> getTotalOrdersCount() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection(_collection).get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Get total revenue
  static Future<double> getTotalRevenue() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .where('status', whereNotIn: [OrderStatus.cancelled.name])
          .get();

      double totalRevenue = 0.0;
      for (var doc in snapshot.docs) {
        OrderModel order = OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
        totalRevenue += order.total;
      }

      return totalRevenue;
    } catch (e) {
      return 0.0;
    }
  }

  // Get orders count by status
  static Future<Map<OrderStatus, int>> getOrdersCountByStatus() async {
    try {
      Map<OrderStatus, int> statusCounts = {};
      for (OrderStatus status in OrderStatus.values) {
        statusCounts[status] = 0;
      }

      QuerySnapshot snapshot = await _firestore.collection(_collection).get();

      for (var doc in snapshot.docs) {
        OrderModel order = OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
        statusCounts[order.status] = (statusCounts[order.status] ?? 0) + 1;
      }

      return statusCounts;
    } catch (e) {
      return {};
    }
  }

  // Get pending orders count
  static Future<int> getPendingOrdersCount() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .where('status', isEqualTo: OrderStatus.pending.name)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Get monthly revenue data for charts
  static Future<List<Map<String, dynamic>>> getMonthlyRevenueData(int months) async {
    try {
      List<Map<String, dynamic>> revenueData = [];
      DateTime now = DateTime.now();

      for (int i = months - 1; i >= 0; i--) {
        DateTime monthStart = DateTime(now.year, now.month - i, 1);
        DateTime monthEnd = DateTime(now.year, now.month - i + 1, 0);

        QuerySnapshot snapshot = await _firestore
            .collection(_collection)
            .where('orderDate', isGreaterThanOrEqualTo: monthStart)
            .where('orderDate', isLessThanOrEqualTo: monthEnd)
            .where('status', whereNotIn: [OrderStatus.cancelled.name])
            .get();

        double monthRevenue = 0.0;
        for (var doc in snapshot.docs) {
          OrderModel order = OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          monthRevenue += order.total;
        }

        revenueData.add({
          'month': monthStart,
          'revenue': monthRevenue,
          'orders': snapshot.docs.length,
        });
      }

      return revenueData;
    } catch (e) {
      return [];
    }
  }

  // Get top customers
  static Future<List<Map<String, dynamic>>> getTopCustomers({int limit = 10}) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .where('status', whereNotIn: [OrderStatus.cancelled.name])
          .get();

      Map<String, Map<String, dynamic>> customerData = {};

      for (var doc in snapshot.docs) {
        OrderModel order = OrderModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);

        if (customerData.containsKey(order.userId)) {
          customerData[order.userId]!['totalSpent'] += order.total;
          customerData[order.userId]!['orderCount']++;
        } else {
          customerData[order.userId] = {
            'userId': order.userId,
            'userName': order.userName,
            'userEmail': order.userEmail,
            'totalSpent': order.total,
            'orderCount': 1,
          };
        }
      }

      List<Map<String, dynamic>> topCustomers = customerData.values.toList();
      topCustomers.sort((a, b) => b['totalSpent'].compareTo(a['totalSpent']));

      return topCustomers.take(limit).toList();
    } catch (e) {
      return [];
    }
  }
}
