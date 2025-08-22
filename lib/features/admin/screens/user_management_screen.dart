import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../common/widgets/custom_button.dart';
import '../../../data/services/user_service.dart';
import '../controllers/user_management_controller.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UserManagementController(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('User Management'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textWhite,
        ),
        body: Consumer<UserManagementController>(
          builder: (context, controller, child) {
            return Column(
              children: [
                // Search and Filter Section
                _buildSearchAndFilterSection(controller),

                // Users List
                Expanded(
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: controller.getUsersStream(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _buildErrorState(context, snapshot.error.toString(), controller);
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      List<Map<String, dynamic>> users = snapshot.data ?? [];

                      // Apply search filter
                      users = controller.applySearchFilter(users);

                      if (users.isEmpty) {
                        return _buildEmptyState(context);
                      }

                      return RefreshIndicator(
                        onRefresh: () async {
                          controller.notifyListeners();
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.all(AppSizes.defaultSpace),
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            final user = users[index];
                            return _UserCard(
                              user: user,
                              controller: controller,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterSection(UserManagementController controller) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      color: AppColors.surface,
      child: Column(
        children: [
          // Search Bar
          TextField(
            onChanged: controller.updateSearchQuery,
            decoration: InputDecoration(
              hintText: 'Search users by name or email...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSizes.md,
                vertical: AppSizes.sm,
              ),
            ),
          ),

          const SizedBox(height: AppSizes.sm),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'All Users',
                  isSelected: controller.selectedFilter == UserFilter.all,
                  onSelected: () => controller.setFilter(UserFilter.all),
                ),
                const SizedBox(width: AppSizes.sm),
                _FilterChip(
                  label: 'Regular Users',
                  isSelected: controller.selectedFilter == UserFilter.regular,
                  onSelected: () => controller.setFilter(UserFilter.regular),
                ),
                const SizedBox(width: AppSizes.sm),
                _FilterChip(
                  label: 'Admin Users',
                  isSelected: controller.selectedFilter == UserFilter.admin,
                  onSelected: () => controller.setFilter(UserFilter.admin),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error, UserManagementController controller) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: AppColors.error,
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            'Error loading users',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            error,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.lg),
          CustomButton(
            text: AppTexts.retry,
            onPressed: () {
              controller.notifyListeners();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            AppTexts.noUsersFound,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            'No users found for the selected filter',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary.withOpacity(0.2),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final Map<String, dynamic> user;
  final UserManagementController controller;

  const _UserCard({
    required this.user,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = user['isAdmin'] ?? false;
    final bool isActive = user['isActive'] ?? true;
    final String profileImageUrl = user['profileImageUrl'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.spaceBtwItems),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.md),
        child: Column(
          children: [
            // User Header with Avatar
            Row(
              children: [
                // Profile Picture
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  backgroundImage: profileImageUrl.isNotEmpty
                      ? NetworkImage(profileImageUrl)
                      : null,
                  child: profileImageUrl.isEmpty
                      ? Icon(
                          Icons.person,
                          size: 30,
                          color: AppColors.primary,
                        )
                      : null,
                ),

                const SizedBox(width: AppSizes.md),

                // User Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim(),
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          // User Type Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSizes.sm,
                              vertical: AppSizes.xs,
                            ),
                            decoration: BoxDecoration(
                              color: isAdmin
                                  ? AppColors.secondary.withOpacity(0.1)
                                  : AppColors.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(AppSizes.cardRadiusXs),
                            ),
                            child: Text(
                              isAdmin ? 'Admin' : 'User',
                              style: TextStyle(
                                color: isAdmin ? AppColors.secondary : AppColors.primary,
                                fontSize: AppSizes.fontSizeXs,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSizes.xs),

                      Text(
                        user['email'] ?? '',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),

                      if (user['phoneNumber'] != null) ...[
                        const SizedBox(height: AppSizes.xs),
                        Row(
                          children: [
                            Icon(
                              Icons.phone,
                              size: AppSizes.iconSm,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppSizes.xs),
                            Text(
                              user['phoneNumber'],
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.sm,
                    vertical: AppSizes.xs,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.success.withOpacity(0.1)
                        : AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppSizes.cardRadiusXs),
                  ),
                  child: Text(
                    isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color: isActive ? AppColors.success : AppColors.error,
                      fontSize: AppSizes.fontSizeXs,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.md),

            // User Details
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Joined: ${_formatDate(user['createdAt']?.toDate() ?? DateTime.now())}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (user['updatedAt'] != null)
                        Text(
                          'Last Updated: ${_formatDate(user['updatedAt'].toDate())}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.md),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => controller.showUserDetails(context, user),
                    icon: const Icon(Icons.visibility, size: AppSizes.iconSm),
                    label: Text('View Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
