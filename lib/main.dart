import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'firebase_options.dart';
import 'routes/app_routes.dart';
import 'utils/constants/colors.dart';
import 'features/authentication/screens/splash_screen.dart';
import 'features/authentication/controllers/login_controller.dart';
import 'features/authentication/controllers/register_controller.dart';
import 'features/authentication/controllers/forgot_password_controller.dart';
import 'features/admin/controllers/admin_dashboard_controller.dart';
import 'features/admin/controllers/admin_navigation_controller.dart';
import 'features/admin/controllers/admin_profile_controller.dart';
import 'features/admin/controllers/category_management_controller.dart';
import 'features/admin/controllers/order_management_controller.dart';
import 'features/admin/controllers/product_management_controller.dart';
import 'features/admin/controllers/user_management_controller.dart';
import 'features/user/controllers/user_home_controller.dart';
import 'features/user/controllers/cart_controller.dart';
import 'features/user/controllers/order_controller.dart';
import 'features/user/controllers/user_profile_controller.dart';
import 'features/user/controllers/shipping_controller.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Preserve the native splash screen
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Remove the native splash screen after Firebase is initialized
  FlutterNativeSplash.remove();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Authentication Controllers
        ChangeNotifierProvider(create: (_) => LoginController()),
        ChangeNotifierProvider(create: (_) => RegisterController()),
        ChangeNotifierProvider(create: (_) => ForgotPasswordController()),

        // Admin Controllers
        ChangeNotifierProvider(create: (_) => AdminDashboardController()),
        ChangeNotifierProvider(create: (_) => AdminNavigationController()),
        ChangeNotifierProvider(create: (_) => AdminProfileController()),
        ChangeNotifierProvider(create: (_) => CategoryManagementController()),
        ChangeNotifierProvider(create: (_) => OrderManagementController()),
        ChangeNotifierProvider(create: (_) => ProductManagementController()),
        ChangeNotifierProvider(create: (_) => UserManagementController()),

        // User Controllers
        ChangeNotifierProvider(create: (_) => UserHomeController()),
        ChangeNotifierProvider(create: (_) => CartController()),
        ChangeNotifierProvider(create: (_) => OrderController()),
        ChangeNotifierProvider(create: (_) => UserProfileController()),
        ChangeNotifierProvider(create: (_) => ShippingController()),
      ],
      child: MaterialApp(
        title: 'BlueSkies Ecommerce',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          primaryColor: AppColors.primary,
          scaffoldBackgroundColor: AppColors.background,
          fontFamily: 'Roboto',
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
        },
        onGenerateRoute: AppRoutes.generateRoute,
      ),
    );
  }
}
