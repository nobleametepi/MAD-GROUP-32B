import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/services/auth_service.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/images.dart';
import '../../../utils/constants/texts.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // Add a small delay for splash screen effect
      await Future.delayed(const Duration(seconds: 3));

      if (!mounted) return;

      // Check current Firebase auth state
      User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        // User is logged in, check their role
        await _checkUserRole(currentUser);
      } else {
        // No user logged in, go to login screen
        _navigateToLogin();
      }
    } catch (e) {
      // If there's any error, default to login screen
      print('Splash screen error: $e');
      if (mounted) {
        _navigateToLogin();
      }
    }
  }

  Future<void> _checkUserRole(User user) async {
    try {
      // Get user data from Firestore
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        bool isAdmin = userData['isAdmin'] ?? false;

        // Navigate based on user role
        if (isAdmin) {
          Navigator.pushReplacementNamed(context, AppRoutes.adminHome);
        } else {
          Navigator.pushReplacementNamed(context, AppRoutes.userHome);
        }
      } else {
        // User document doesn't exist, sign out and go to login
        await FirebaseAuth.instance.signOut();
        _navigateToLogin();
      }
    } catch (e) {
      print('Error checking user role: $e');
      // If there's an error, sign out and go to login
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        _navigateToLogin();
      }
    }
  }

  void _navigateToLogin() {
    if (mounted) {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Logo/Icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(90),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withAlpha(150),
                    spreadRadius: 2,
                    blurRadius: 6,
                    offset: const Offset(2, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(90),
                child: Image.asset(
                  AppImages.appLogo,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // App Name
            Text(
              AppTexts.appName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: AppColors.textWhite,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // App Tagline
            Text(
              AppTexts.appTagline,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textWhite.withOpacity(0.8),
              ),
            ),

            const SizedBox(height: 48),

            // Loading indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
