import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import '../../../data/services/auth_service.dart';
import '../../../data/services/user_service.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../common/widgets/custom_text_field.dart';
import '../../../common/widgets/custom_button.dart';

class AdminProfileController extends ChangeNotifier {
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = false;
  String _firstName = '';
  String _lastName = '';
  String _email = '';
  String _phoneNumber = '';
  String _profileImageUrl = '';
  DateTime _createdAt = DateTime.now();

  // Getters
  bool get isLoading => _isLoading;
  String get firstName => _firstName;
  String get lastName => _lastName;
  String get email => _email;
  String get phoneNumber => _phoneNumber;
  String get profileImageUrl => _profileImageUrl;
  DateTime get createdAt => _createdAt;

  // Load user profile data
  Future<void> loadUserProfile() async {
    _setLoading(true);

    try {
      final currentUser = AuthService.currentUser;
      if (currentUser != null) {
        final userData = await UserService.getUserById(currentUser.uid);
        if (userData != null) {
          _firstName = userData['firstName'] ?? '';
          _lastName = userData['lastName'] ?? '';
          _email = userData['email'] ?? '';
          _phoneNumber = userData['phoneNumber'] ?? '';
          _profileImageUrl = userData['profileImageUrl'] ?? '';
          _createdAt = userData['createdAt']?.toDate() ?? DateTime.now();
        }
      }
    } catch (e) {
      _showToast('Error loading profile: $e', isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  // Show image source selection dialog
  Future<void> showImageSourceDialog(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppTexts.updateProfilePicture),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(AppTexts.takePhoto),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(AppTexts.chooseFromGallery),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            if (_profileImageUrl.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete, color: AppColors.error),
                title: const Text('Remove Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _removeProfileImage();
                },
              ),
          ],
        ),
      ),
    );
  }

  // Pick image from camera or gallery
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image != null) {
        await _updateProfileImage(File(image.path));
      }
    } catch (e) {
      _showToast('Error selecting image: $e', isSuccess: false);
    }
  }

  // Update profile image
  Future<void> _updateProfileImage(File imageFile) async {
    _setLoading(true);

    try {
      final currentUser = AuthService.currentUser;
      if (currentUser != null) {
        await UserService.updateUserProfile(
          userId: currentUser.uid,
          profileImage: imageFile,
        );

        // Reload profile to get new image URL
        await loadUserProfile();
        _showToast('Profile picture updated successfully', isSuccess: true);
      }
    } catch (e) {
      _showToast('Error updating profile picture: $e', isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  // Remove profile image
  Future<void> _removeProfileImage() async {
    _setLoading(true);

    try {
      final currentUser = AuthService.currentUser;
      if (currentUser != null) {
        // Delete old image if exists
        if (_profileImageUrl.isNotEmpty) {
          await UserService.deleteProfileImage(_profileImageUrl);
        }

        await UserService.updateUserProfile(
          userId: currentUser.uid,
          profileImage: null,
        );

        _profileImageUrl = '';
        notifyListeners();
        _showToast('Profile picture removed successfully', isSuccess: true);
      }
    } catch (e) {
      _showToast('Error removing profile picture: $e', isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  // Show edit profile dialog
  Future<void> showEditProfileDialog(BuildContext context) async {
    final firstNameController = TextEditingController(text: _firstName);
    final lastNameController = TextEditingController(text: _lastName);
    final phoneController = TextEditingController(text: _phoneNumber);
    final formKey = GlobalKey<FormState>();

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(AppTexts.editProfile),
        content: SizedBox(
          width: double.maxFinite,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: firstNameController,
                  labelText: AppTexts.firstName,
                  hintText: AppTexts.enterFirstName,
                  prefixIcon: const Icon(Icons.person),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return AppTexts.firstNameRequired;
                    }
                    return null;
                  },
                ),

                const SizedBox(height: AppSizes.spaceBtwItems),

                CustomTextField(
                  controller: lastNameController,
                  labelText: AppTexts.lastName,
                  hintText: AppTexts.enterLastName,
                  prefixIcon: const Icon(Icons.person),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return AppTexts.lastNameRequired;
                    }
                    return null;
                  },
                ),

                const SizedBox(height: AppSizes.spaceBtwItems),

                CustomTextField(
                  controller: phoneController,
                  labelText: AppTexts.phoneNumber,
                  hintText: AppTexts.enterPhoneNumber,
                  prefixIcon: const Icon(Icons.phone),
                  keyboardType: TextInputType.phone,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppTexts.cancel),
          ),
          CustomButton(
            text: AppTexts.update,
            onPressed: _isLoading ? null : () async {
              if (formKey.currentState!.validate()) {
                await _updateProfile(
                  context,
                  firstNameController.text.trim(),
                  lastNameController.text.trim(),
                  phoneController.text.trim(),
                );
              }
            },
            isLoading: _isLoading,
            width: 100,
          ),
        ],
      ),
    );
  }

  // Update profile information
  Future<void> _updateProfile(
    BuildContext context,
    String firstName,
    String lastName,
    String phoneNumber,
  ) async {
    _setLoading(true);

    try {
      final currentUser = AuthService.currentUser;
      if (currentUser != null) {
        await UserService.updateUserProfile(
          userId: currentUser.uid,
          firstName: firstName,
          lastName: lastName,
          phoneNumber: phoneNumber.isNotEmpty ? phoneNumber : null,
        );

        _firstName = firstName;
        _lastName = lastName;
        _phoneNumber = phoneNumber;

        Navigator.of(context).pop();
        _showToast(AppTexts.profileUpdated, isSuccess: true);
      }
    } catch (e) {
      _showToast('Error updating profile: $e', isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  // Show change password dialog
  Future<void> showChangePasswordDialog(BuildContext context) async {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscureCurrentPassword = true;
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(AppTexts.changePassword),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField(
                    controller: currentPasswordController,
                    labelText: AppTexts.currentPassword,
                    hintText: 'Enter current password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    obscureText: obscureCurrentPassword,
                    suffixIcon: Icon(
                      obscureCurrentPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onSuffixIconTap: () {
                      setState(() {
                        obscureCurrentPassword = !obscureCurrentPassword;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Current password is required';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppSizes.spaceBtwItems),

                  CustomTextField(
                    controller: newPasswordController,
                    labelText: AppTexts.newPassword,
                    hintText: 'Enter new password',
                    prefixIcon: const Icon(Icons.lock),
                    obscureText: obscureNewPassword,
                    suffixIcon: Icon(
                      obscureNewPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onSuffixIconTap: () {
                      setState(() {
                        obscureNewPassword = !obscureNewPassword;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'New password is required';
                      }
                      if (value.length < 6) {
                        return AppTexts.passwordTooShort;
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppSizes.spaceBtwItems),

                  CustomTextField(
                    controller: confirmPasswordController,
                    labelText: AppTexts.confirmPassword,
                    hintText: 'Confirm new password',
                    prefixIcon: const Icon(Icons.lock),
                    obscureText: obscureConfirmPassword,
                    suffixIcon: Icon(
                      obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onSuffixIconTap: () {
                      setState(() {
                        obscureConfirmPassword = !obscureConfirmPassword;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please confirm your new password';
                      }
                      if (value != newPasswordController.text) {
                        return AppTexts.passwordMismatch;
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppTexts.cancel),
            ),
            CustomButton(
              text: AppTexts.update,
              onPressed: _isLoading ? null : () async {
                if (formKey.currentState!.validate()) {
                  await _changePassword(
                    context,
                    currentPasswordController.text,
                    newPasswordController.text,
                  );
                }
              },
              isLoading: _isLoading,
              width: 100,
            ),
          ],
        ),
      ),
    );
  }

  // Change password
  Future<void> _changePassword(
    BuildContext context,
    String currentPassword,
    String newPassword,
  ) async {
    _setLoading(true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && currentUser.email != null) {
        // Re-authenticate user with current password
        final credential = EmailAuthProvider.credential(
          email: currentUser.email!,
          password: currentPassword,
        );

        await currentUser.reauthenticateWithCredential(credential);

        // Update password
        await currentUser.updatePassword(newPassword);

        Navigator.of(context).pop();
        _showToast(AppTexts.passwordUpdated, isSuccess: true);
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'wrong-password':
          errorMessage = 'Current password is incorrect';
          break;
        case 'weak-password':
          errorMessage = AppTexts.weakPassword;
          break;
        default:
          errorMessage = 'Error updating password: ${e.message}';
      }
      _showToast(errorMessage, isSuccess: false);
    } catch (e) {
      _showToast('Error updating password: $e', isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  // Format date
  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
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
