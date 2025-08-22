import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/images.dart';
import '../../../utils/constants/sizes.dart';
import '../../../utils/constants/texts.dart';
import '../../../common/widgets/custom_text_field.dart';
import '../../../common/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../controllers/register_controller.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RegisterController(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.defaultSpace),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                const _RegisterHeader(),

                const SizedBox(height: AppSizes.spaceBtwSections),

                // Register Form
                const _RegisterForm(),

                const SizedBox(height: AppSizes.spaceBtwItems),

                // Sign In Link
                const _SignInLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisterHeader extends StatelessWidget {
  const _RegisterHeader();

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
          AppTexts.createAccount,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Text(
          AppTexts.signUpInstruction,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RegisterForm extends StatelessWidget {
  const _RegisterForm();

  @override
  Widget build(BuildContext context) {
    return Consumer<RegisterController>(
      builder: (context, controller, child) {
        return Form(
          key: controller.formKey,
          child: Column(
            children: [
              // First Name Field
              CustomTextField(
                controller: controller.firstNameController,
                hintText: AppTexts.enterFirstName,
                labelText: AppTexts.firstName,
                prefixIcon: const Icon(Icons.person_outline),
                validator: controller.validateFirstName,
              ),

              const SizedBox(height: AppSizes.spaceBtwItems),

              // Last Name Field
              CustomTextField(
                controller: controller.lastNameController,
                hintText: AppTexts.enterLastName,
                labelText: AppTexts.lastName,
                prefixIcon: const Icon(Icons.person_outline),
                validator: controller.validateLastName,
              ),

              const SizedBox(height: AppSizes.spaceBtwItems),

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

              const SizedBox(height: AppSizes.spaceBtwItems),

              // Confirm Password Field
              CustomTextField(
                controller: controller.confirmPasswordController,
                hintText: AppTexts.confirmPassword,
                labelText: AppTexts.confirmPassword,
                obscureText: controller.obscureConfirmPassword,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: Icon(
                  controller.obscureConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onSuffixIconTap: controller.toggleConfirmPasswordVisibility,
                validator: controller.validateConfirmPassword,
              ),

              const SizedBox(height: AppSizes.lg),

              // Sign Up Button
              CustomButton(
                text: AppTexts.signUp,
                onPressed: () => controller.signUp(context),
                isLoading: controller.isLoading,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SignInLink extends StatelessWidget {
  const _SignInLink();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppTexts.alreadyHaveAccount,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: Text(
              AppTexts.signIn,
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
