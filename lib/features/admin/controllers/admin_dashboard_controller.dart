import 'package:flutter/material.dart';
import '../../../data/services/order_service.dart';
import '../../../data/services/product_service.dart';
import '../../../data/services/user_service.dart';
import '../../../data/services/category_service.dart';
import '../../../data/models/order.dart';

class AdminDashboardController extends ChangeNotifier {
  bool _isLoading = false;

  // Analytics data
  double _totalRevenue = 0.0;
  int _totalOrders = 0;
  int _totalProducts = 0;
  int _totalUsers = 0;

  double _currentMonthRevenue = 0.0;
  double _revenueGrowth = 0.0;
  double _orderGrowth = 0.0;

  List<Map<String, dynamic>> _recentActivities = [];

  // Getters
  bool get isLoading => _isLoading;
  double get totalRevenue => _totalRevenue;
  int get totalOrders => _totalOrders;
  int get totalProducts => _totalProducts;
  int get totalUsers => _totalUsers;
  double get currentMonthRevenue => _currentMonthRevenue;
  double get revenueGrowth => _revenueGrowth;
  double get orderGrowth => _orderGrowth;
  List<Map<String, dynamic>> get recentActivities => _recentActivities;

  // Load dashboard data
  Future<void> loadDashboardData() async {
    _setLoading(true);

    try {
      // Load analytics data in parallel
      await Future.wait([
        _loadRevenueData(),
        _loadOrdersData(),
        _loadProductsData(),
        _loadUsersData(),
        _loadRecentActivities(),
      ]);
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
      // Set fallback data if Firebase calls fail
      _setFallbackData();
    } finally {
      _setLoading(false);
    }
  }

  // Load revenue data from Firebase
  Future<void> _loadRevenueData() async {
    try {
      final now = DateTime.now();
      final currentMonth = DateTime(now.year, now.month, 1);
      final previousMonth = DateTime(now.year, now.month - 1, 1);
      final previousMonthEnd = currentMonth.subtract(const Duration(days: 1));

      // Get all orders for total revenue
      final allOrdersStream = OrderService.getAllOrders();
      final allOrders = await allOrdersStream.first;
      _totalRevenue = allOrders.fold(0.0, (sum, order) => sum + order.total);

      // Get current month orders
      final currentMonthOrders = allOrders.where((order) =>
        order.orderDate.isAfter(currentMonth) && order.orderDate.isBefore(now)).toList();
      _currentMonthRevenue = currentMonthOrders.fold(0.0, (sum, order) => sum + order.total);

      // Get previous month orders for comparison
      final previousMonthOrders = allOrders.where((order) =>
        order.orderDate.isAfter(previousMonth) && order.orderDate.isBefore(previousMonthEnd)).toList();
      final previousMonthRevenue = previousMonthOrders.fold(0.0, (sum, order) => sum + order.total);

      // Calculate growth percentage
      _revenueGrowth = _calculateGrowthPercentage(previousMonthRevenue, _currentMonthRevenue);

    } catch (e) {
      debugPrint('Error loading revenue data: $e');
      _totalRevenue = 0.0;
      _currentMonthRevenue = 0.0;
      _revenueGrowth = 0.0;
    }
  }

  // Load orders data from Firebase
  Future<void> _loadOrdersData() async {
    try {
      final now = DateTime.now();
      final currentMonth = DateTime(now.year, now.month, 1);
      final previousMonth = DateTime(now.year, now.month - 1, 1);
      final previousMonthEnd = currentMonth.subtract(const Duration(days: 1));

      // Get all orders
      final allOrdersStream = OrderService.getAllOrders();
      final allOrders = await allOrdersStream.first;
      _totalOrders = allOrders.length;

      // Get current month orders count
      final currentMonthOrdersCount = allOrders.where((order) =>
        order.orderDate.isAfter(currentMonth) && order.orderDate.isBefore(now)).length;

      // Get previous month orders count
      final previousMonthOrdersCount = allOrders.where((order) =>
        order.orderDate.isAfter(previousMonth) && order.orderDate.isBefore(previousMonthEnd)).length;

      // Calculate order growth
      _orderGrowth = _calculateGrowthPercentage(
        previousMonthOrdersCount.toDouble(),
        currentMonthOrdersCount.toDouble()
      );

    } catch (e) {
      debugPrint('Error loading orders data: $e');
      _totalOrders = 0;
      _orderGrowth = 0.0;
    }
  }

  // Load products data from Firebase
  Future<void> _loadProductsData() async {
    try {
      final productsStream = ProductService.getProducts();
      final products = await productsStream.first;
      _totalProducts = products.length;
    } catch (e) {
      debugPrint('Error loading products data: $e');
      _totalProducts = 0;
    }
  }

  // Load users data from Firebase
  Future<void> _loadUsersData() async {
    try {
      final usersStream = UserService.getAllUsers();
      final users = await usersStream.first;
      _totalUsers = users.length;
    } catch (e) {
      debugPrint('Error loading users data: $e');
      _totalUsers = 0;
    }
  }

  // Load recent activities from Firebase
  Future<void> _loadRecentActivities() async {
    try {
      final recentOrdersStream = OrderService.getRecentOrders();
      final recentOrders = await recentOrdersStream.first;

      _recentActivities = recentOrders.take(5).map((order) {
        return {
          'title': 'New Order #${order.id.substring(0, 8)}',
          'subtitle': 'Customer: ${order.userName}',
          'time': _formatOrderTime(order.orderDate),
          'icon': Icons.shopping_cart,
        };
      }).toList();

      // Add product activities if we have recent products
      final productsStream = ProductService.getProducts();
      final products = await productsStream.first;
      final recentProducts = products.take(2).toList();

      for (final product in recentProducts) {
        _recentActivities.add({
          'title': 'Product Added',
          'subtitle': product.name,
          'time': _formatOrderTime(product.createdAt),
          'icon': Icons.add_box,
        });
      }

      // Sort by most recent
      _recentActivities.sort((a, b) =>
        _parseTimeString(b['time']).compareTo(_parseTimeString(a['time'])));

    } catch (e) {
      debugPrint('Error loading recent activities: $e');
      _recentActivities = [];
    }
  }

  // Helper method to calculate growth percentage
  double _calculateGrowthPercentage(double previous, double current) {
    if (previous == 0) {
      return current > 0 ? 100.0 : 0.0;
    }
    return ((current - previous) / previous) * 100;
  }

  // Helper method to format order time
  String _formatOrderTime(DateTime orderDate) {
    final now = DateTime.now();
    final difference = now.difference(orderDate);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} min ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${orderDate.day}/${orderDate.month}';
    }
  }

  // Helper method to parse time string for sorting
  DateTime _parseTimeString(String timeString) {
    final now = DateTime.now();

    if (timeString.contains('min ago')) {
      final minutes = int.tryParse(timeString.split(' ')[0]) ?? 0;
      return now.subtract(Duration(minutes: minutes));
    } else if (timeString.contains('h ago')) {
      final hours = int.tryParse(timeString.split('h')[0]) ?? 0;
      return now.subtract(Duration(hours: hours));
    } else if (timeString == 'Yesterday') {
      return now.subtract(const Duration(days: 1));
    } else if (timeString.contains('days ago')) {
      final days = int.tryParse(timeString.split(' ')[0]) ?? 0;
      return now.subtract(Duration(days: days));
    } else {
      // Try to parse date format like "15/7"
      final parts = timeString.split('/');
      if (parts.length == 2) {
        final day = int.tryParse(parts[0]) ?? 1;
        final month = int.tryParse(parts[1]) ?? 1;
        return DateTime(now.year, month, day);
      }
    }

    return now;
  }

  // Set fallback data when Firebase calls fail
  void _setFallbackData() {
    _totalRevenue = 0.0;
    _totalOrders = 0;
    _totalProducts = 0;
    _totalUsers = 0;
    _currentMonthRevenue = 0.0;
    _revenueGrowth = 0.0;
    _orderGrowth = 0.0;
    _recentActivities = [];
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Format currency for display
  String formatCurrency(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    } else {
      return amount.toStringAsFixed(2);
    }
  }
}
