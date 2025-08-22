import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../common/widgets/custom_text_field.dart';
import '../../../common/widgets/custom_button.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/user_service.dart';
import '../../../routes/app_routes.dart';
import '../controllers/admin_profile_controller.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminProfileController()..loadUserProfile(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Admin Profile'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textWhite,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await AuthService.signOut();
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              },
            ),
          ],
        ),
        body: Consumer<AdminProfileController>(
          builder: (context, controller, child) {
            if (controller.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.defaultSpace),
              child: Column(
                children: [
                  // Profile Header
                  _buildProfileHeader(context, controller),

                  const SizedBox(height: AppSizes.spaceBtwSections),

                  // Profile Information Card
                  _buildProfileInfoCard(context, controller),

                  const SizedBox(height: AppSizes.spaceBtwItems),

                  // Security Settings Card
                  _buildSecurityCard(context, controller),

                  const SizedBox(height: AppSizes.spaceBtwItems),

                  // Account Actions Card
                  _buildAccountActionsCard(context, controller),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, AdminProfileController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
      ),
      child: Column(
        children: [
          // Profile Picture
          GestureDetector(
            onTap: () => controller.showImageSourceDialog(context),
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: AppColors.textWhite.withOpacity(0.2),
                  backgroundImage: controller.profileImageUrl.isNotEmpty
                      ? NetworkImage(controller.profileImageUrl)
                      : null,
                  child: controller.profileImageUrl.isEmpty
                      ? Icon(
                          Icons.person,
                          size: 60,
                          color: AppColors.textWhite,
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.textWhite,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.camera_alt,
                      size: 20,
                      color: AppColors.textWhite,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSizes.md),

          // Admin Name
          Text(
            '${controller.firstName} ${controller.lastName}',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.textWhite,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: AppSizes.sm),

          // Admin Badge
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.md,
              vertical: AppSizes.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.textWhite.withOpacity(0.2),
              borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  size: AppSizes.iconSm,
                  color: AppColors.textWhite,
                ),
                const SizedBox(width: AppSizes.xs),
                Text(
                  'Administrator',
                  style: TextStyle(
                    color: AppColors.textWhite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSizes.sm),

          // Email
          Text(
            controller.email,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textWhite.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfoCard(BuildContext context, AdminProfileController controller) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Profile Information',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => controller.showEditProfileDialog(context),
                  icon: const Icon(Icons.edit, size: AppSizes.iconSm),
                  label: Text(AppTexts.edit),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.md),

            _buildInfoItem(context, 'First Name', controller.firstName),
            _buildInfoItem(context, 'Last Name', controller.lastName),
            _buildInfoItem(context, 'Email', controller.email),
            _buildInfoItem(context, 'Phone Number', controller.phoneNumber.isEmpty ? 'Not provided' : controller.phoneNumber),
            _buildInfoItem(context, 'Member Since', controller.formatDate(controller.createdAt)),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityCard(BuildContext context, AdminProfileController controller) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Security Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: AppSizes.md),

            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                ),
                child: Icon(
                  Icons.lock_outline,
                  color: AppColors.warning,
                ),
              ),
              title: Text(AppTexts.changePassword),
              subtitle: const Text('Update your password for better security'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => controller.showChangePasswordDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountActionsCard(BuildContext context, AdminProfileController controller) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Account Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: AppSizes.md),

            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                ),
                child: Icon(
                  Icons.refresh,
                  color: AppColors.info,
                ),
              ),
              title: const Text('Refresh Profile'),
              subtitle: const Text('Reload profile information'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => controller.loadUserProfile(),
            ),

            const Divider(),

            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                ),
                child: Icon(
                  Icons.logout,
                  color: AppColors.error,
                ),
              ),
              title: Text(AppTexts.signOut),
              subtitle: const Text('Sign out from your admin account'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () async {
                await AuthService.signOut();
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
