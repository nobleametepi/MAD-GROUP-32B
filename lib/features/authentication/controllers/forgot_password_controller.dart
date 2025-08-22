import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../data/services/auth_service.dart';
import '../../../utils/constants/texts.dart';
import '../../../routes/app_routes.dart';

class ForgotPasswordController extends ChangeNotifier {
  final TextEditingController emailController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  bool _isLoading = false;

  bool get isLoading => _isLoading;

  Future<void> sendPasswordResetEmail(BuildContext context) async {
    if (!formKey.currentState!.validate()) return;

    _setLoading(true);

    try {
      await AuthService.resetPassword(emailController.text.trim());
      _showToast(AppTexts.passwordResetSent, isSuccess: true);

      // Navigate back to login screen after sending reset email
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _showToast(String message, {required bool isSuccess}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isSuccess ? Colors.green : Colors.red,
      textColor: Colors.white,
    );
  }

  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return AppTexts.emailRequired;
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return AppTexts.invalidEmail;
    }
    return null;
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }
}
