import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../data/services/user_service.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../common/widgets/custom_button.dart';

enum UserFilter {
  all,
  regular,
  admin,
}

class UserManagementController extends ChangeNotifier {
  String _searchQuery = '';
  UserFilter _selectedFilter = UserFilter.all;
  bool _isLoading = false;

  String get searchQuery => _searchQuery;
  UserFilter get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;

  // Update search query
  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Set filter
  void setFilter(UserFilter filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  // Get users stream based on filter
  Stream<List<Map<String, dynamic>>> getUsersStream() {
    switch (_selectedFilter) {
      case UserFilter.admin:
        return UserService.getAdminUsers();
      case UserFilter.regular:
        return UserService.getRegularUsers();
      case UserFilter.all:
      default:
        return UserService.getAllUsers();
    }
  }

  // Apply search filter to users list
  List<Map<String, dynamic>> applySearchFilter(List<Map<String, dynamic>> users) {
    if (_searchQuery.isEmpty) return users;

    return users.where((user) {
      final firstName = (user['firstName'] ?? '').toLowerCase();
      final lastName = (user['lastName'] ?? '').toLowerCase();
      final email = (user['email'] ?? '').toLowerCase();
      final searchLower = _searchQuery.toLowerCase();

      return firstName.contains(searchLower) ||
             lastName.contains(searchLower) ||
             email.contains(searchLower);
    }).toList();
  }

  // Show user details dialog
  Future<void> showUserDetails(BuildContext context, Map<String, dynamic> user) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('User Details'),
        content: SizedBox(
          width: double.maxFinite,
          height: MediaQuery.of(context).size.height * 0.5,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Picture
                Center(
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    backgroundImage: (user['profileImageUrl'] ?? '').isNotEmpty
                        ? NetworkImage(user['profileImageUrl'])
                        : null,
                    child: (user['profileImageUrl'] ?? '').isEmpty
                        ? Icon(
                            Icons.person,
                            size: 50,
                            color: AppColors.primary,
                          )
                        : null,
                  ),
                ),

                const SizedBox(height: AppSizes.lg),

                // Personal Information
                _buildSectionTitle(context, 'Personal Information'),
                _buildInfoRow(context, 'First Name', user['firstName'] ?? 'N/A'),
                _buildInfoRow(context, 'Last Name', user['lastName'] ?? 'N/A'),
                _buildInfoRow(context, 'Email', user['email'] ?? 'N/A'),
                _buildInfoRow(context, 'Phone', user['phoneNumber'] ?? 'N/A'),

                const SizedBox(height: AppSizes.lg),

                // Account Information
                _buildSectionTitle(context, 'Account Information'),
                _buildInfoRow(context, 'User Type', (user['isAdmin'] ?? false) ? 'Admin' : 'Regular User'),
                _buildInfoRow(context, 'Status', (user['isActive'] ?? true) ? 'Active' : 'Inactive'),
                _buildInfoRow(context, 'Created', _formatDate(user['createdAt']?.toDate() ?? DateTime.now())),
                if (user['updatedAt'] != null)
                  _buildInfoRow(context, 'Last Updated', _formatDate(user['updatedAt'].toDate())),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppTexts.ok),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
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
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  // Toggle admin status
  Future<void> toggleAdminStatus(Map<String, dynamic> user) async {
    final bool currentAdminStatus = user['isAdmin'] ?? false;
    final String userId = user['id'];

    try {
      await UserService.toggleUserAdminStatus(userId, !currentAdminStatus);
      _showToast(
        currentAdminStatus
            ? 'Admin privileges removed successfully'
            : 'User promoted to admin successfully',
        isSuccess: true,
      );
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
    }
  }

  // Toggle user active status
  Future<void> toggleUserStatus(Map<String, dynamic> user) async {
    final bool currentActiveStatus = user['isActive'] ?? true;
    final String userId = user['id'];

    try {
      if (currentActiveStatus) {
        await UserService.deactivateUser(userId);
        _showToast('User deactivated successfully', isSuccess: true);
      } else {
        await UserService.reactivateUser(userId);
        _showToast('User reactivated successfully', isSuccess: true);
      }
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Show toast message
  void _showToast(String message, {required bool isSuccess}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isSuccess ? AppColors.success : AppColors.error,
      textColor: AppColors.textWhite,
    );
  }
}
