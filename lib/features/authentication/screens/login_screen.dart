import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/images.dart';
import '../../../utils/constants/sizes.dart';
import '../../../utils/constants/texts.dart';
import '../../../common/widgets/custom_text_field.dart';
import '../../../common/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../controllers/login_controller.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoginController(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.defaultSpace),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSizes.spaceBtwSections),

                // Header
                const _LoginHeader(),

                const SizedBox(height: AppSizes.spaceBtwSections),

                // Login Form
                const _LoginForm(),

                const SizedBox(height: AppSizes.spaceBtwItems),

                // Sign Up Link
                const _SignUpLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(90), // Rounded corners
            boxShadow: [
              BoxShadow(
                color: Colors.white.withAlpha(150), // Shadow color
                spreadRadius: 2,
                blurRadius: 6,
                offset: Offset(2, 4), // Shadow position
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(90), // Match the container
            child: Image.asset(
              AppImages.appLogo,
              fit: BoxFit.cover,
            ),
          ),
        ),
        SizedBox(height: AppSizes.sm),
        Text(
          AppTexts.appName,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Text(
          AppTexts.signInInstruction,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm();

  @override
  Widget build(BuildContext context) {
    return Consumer<LoginController>(
      builder: (context, controller, child) {
        return Form(
          key: controller.formKey,
          child: Column(
            children: [
              // Email Field
              CustomTextField(
                controller: controller.emailController,
                hintText: AppTexts.enterEmail,
                labelText: AppTexts.email,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: const Icon(Icons.email_outlined),
                validator: controller.validateEmail,
              ),

              const SizedBox(height: AppSizes.spaceBtwItems),

              // Password Field
              CustomTextField(
                controller: controller.passwordController,
                hintText: AppTexts.enterPassword,
                labelText: AppTexts.password,
                obscureText: controller.obscurePassword,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: Icon(
                  controller.obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onSuffixIconTap: controller.togglePasswordVisibility,
                validator: controller.validatePassword,
              ),

              const SizedBox(height: AppSizes.sm),

              // Remember Me & Forgot Password
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: controller.rememberMe,
                        onChanged: (_) => controller.toggleRememberMe(),
                        activeColor: AppColors.primary,
                      ),
                      Text(
                        AppTexts.rememberMe,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.forgotPassword);
                    },
                    child: Text(
                      AppTexts.forgotPassword,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSizes.spaceBtwItems),

              // Sign In Button
              CustomButton(
                text: AppTexts.signIn,
                onPressed: () => controller.signIn(context),
                isLoading: controller.isLoading,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SignUpLink extends StatelessWidget {
  const _SignUpLink();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppTexts.dontHaveAccount,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          TextButton(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.register);
            },
            child: Text(
              AppTexts.signUp,
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
