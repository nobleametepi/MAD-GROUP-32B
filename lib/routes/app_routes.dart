import 'package:flutter/material.dart';
import '../features/authentication/screens/login_screen.dart';
import '../features/authentication/screens/register_screen.dart';
import '../features/authentication/screens/forgot_password_screen.dart';
import '../features/admin/screens/admin_home_screen.dart';
import '../features/user/screens/user_home_screen.dart';
import '../features/admin/screens/product_management_screen.dart';
import '../features/admin/screens/order_management_screen.dart';
import '../features/admin/screens/user_management_screen.dart';
import '../features/admin/screens/admin_profile_screen.dart';
import '../features/admin/screens/category_management_screen.dart';
import '../features/user/screens/products_screen.dart';
import '../features/user/screens/cart_screen.dart';
import '../features/user/screens/orders_screen.dart';
import '../features/user/screens/user_profile_screen.dart';
import '../features/user/screens/product_details_screen.dart';
import '../features/user/screens/category_products_screen.dart';
import '../features/user/screens/checkout_screen.dart';
import '../features/user/screens/order_details_screen.dart';

class AppRoutes {
  // Authentication Routes
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // Admin Routes
  static const String adminHome = '/admin/home';
  static const String adminProducts = '/admin/products';
  static const String adminOrders = '/admin/orders';
  static const String adminUsers = '/admin/users';
  static const String adminProfile = '/admin/profile';
  static const String adminCategories = '/admin/categories';
  static const String addProduct = '/admin/add-product';
  static const String addCategory = '/admin/add-category';
  static const String adminAnalytics = '/admin/analytics';

  // User Routes
  static const String userHome = '/user/home';
  static const String userProducts = '/user/products';
  static const String userCart = '/user/cart';
  static const String userOrders = '/user/orders';
  static const String userProfile = '/user/profile';

  // Common Routes
  static const String productDetails = '/product-details';
  static const String checkout = '/checkout';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      // Authentication Routes
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case forgotPassword:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());

      // Admin Routes - All admin routes now go through AdminHomeScreen with proper navigation
      case adminHome:
      case adminProducts:
      case addProduct:
      case adminCategories:
      case addCategory:
      case adminOrders:
      case adminUsers:
      case adminProfile:
      case adminAnalytics:
        return MaterialPageRoute(
          builder: (_) => AdminHomeScreen(initialRoute: settings.name),
        );

      // User Routes
      case userHome:
        return MaterialPageRoute(builder: (_) => const UserHomeScreen());
      case userProducts:
        return MaterialPageRoute(builder: (_) => const ProductsScreen());
      case userCart:
        return MaterialPageRoute(builder: (_) => const CartScreen());
      case userOrders:
        return MaterialPageRoute(builder: (_) => const OrdersScreen());
      case userProfile:
        return MaterialPageRoute(builder: (_) => const UserProfileScreen());

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Page Not Found')),
            body: const Center(
              child: Text('404 - Page Not Found'),
            ),
          ),
        );
    }
  }
}
