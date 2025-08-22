import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../data/models/user_model.dart';
import '../../../data/services/user_service.dart';

class UserProfileController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isUploadingImage = false;
  String _errorMessage = '';

  // Getters
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isUploadingImage => _isUploadingImage;
  String get errorMessage => _errorMessage;

  // Convenience getters for backward compatibility
  String get userName => _currentUser?.fullName ?? '';
  String get userEmail => _currentUser?.email ?? '';
  String get userPhone => _currentUser?.phoneNumber ?? '';
  String get profileImageUrl => _currentUser?.profileImageUrl ?? '';
  String get firstName => _currentUser?.firstName ?? '';
  String get lastName => _currentUser?.lastName ?? '';
  String get displayName => _currentUser?.displayName ?? '';
  String get initials => _currentUser?.initials ?? 'U';

  Future<void> loadUserProfile() async {
    try {
      _isLoading = true;
      _errorMessage = '';
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) {
        _errorMessage = 'No authenticated user found';
        return;
      }

      final userData = await UserService.getUserById(user.uid);

      if (userData != null) {
        _currentUser = UserModel.fromMap(userData, user.uid);
      } else {
        // Create user document if it doesn't exist
        _currentUser = UserModel(
          id: user.uid,
          email: user.email ?? '',
          firstName: user.displayName?.split(' ').first ?? '',
          lastName: user.displayName?.split(' ').skip(1).join(' ') ?? '',
          profileImageUrl: user.photoURL,
          createdAt: DateTime.now(),
        );

        await _createUserDocument(_currentUser!);
      }

    } catch (e) {
      _errorMessage = 'Error loading user profile: $e';
      print(_errorMessage);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    String? firstName,
    String? lastName,
    String? phoneNumber,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = '';
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null || _currentUser == null) {
        _errorMessage = 'No authenticated user found';
        return false;
      }

      // Update the local user model
      _currentUser = _currentUser!.copyWith(
        firstName: firstName ?? _currentUser!.firstName,
        lastName: lastName ?? _currentUser!.lastName,
        phoneNumber: phoneNumber ?? _currentUser!.phoneNumber,
        updatedAt: DateTime.now(),
      );

      // Update in Firestore using UserService
      await UserService.updateUserProfile(
        userId: user.uid,
        firstName: _currentUser!.firstName,
        lastName: _currentUser!.lastName,
        phoneNumber: _currentUser!.phoneNumber,
      );

      // Update Firebase Auth display name
      await user.updateDisplayName(_currentUser!.fullName);

      return true;

    } catch (e) {
      _errorMessage = 'Error updating profile: $e';
      print(_errorMessage);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfileImage() async {
    try {
      _isUploadingImage = true;
      _errorMessage = '';
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null || _currentUser == null) {
        _errorMessage = 'No authenticated user found';
        return false;
      }

      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );

      if (image == null) return false;

      // Upload using UserService
      await UserService.updateUserProfile(
        userId: user.uid,
        profileImage: File(image.path),
      );

      // Reload user profile to get updated image URL
      await loadUserProfile();

      return true;

    } catch (e) {
      _errorMessage = 'Error updating profile image: $e';
      print(_errorMessage);
      return false;
    } finally {
      _isUploadingImage = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword(String currentPassword, String newPassword) async {
    try {
      _errorMessage = '';
      final user = _auth.currentUser;
      if (user == null) {
        _errorMessage = 'No authenticated user found';
        return false;
      }

      // Re-authenticate user
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(newPassword);

      return true;

    } catch (e) {
      if (e.toString().contains('wrong-password')) {
        _errorMessage = 'Current password is incorrect';
      } else if (e.toString().contains('weak-password')) {
        _errorMessage = 'New password is too weak';
      } else {
        _errorMessage = 'Error changing password: $e';
      }
      print(_errorMessage);
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _currentUser = null;
      _errorMessage = '';
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error signing out: $e';
      print(_errorMessage);
    }
  }

  Future<void> _createUserDocument(UserModel user) async {
    await _firestore.collection('users').doc(user.id).set({
      'email': user.email,
      'firstName': user.firstName,
      'lastName': user.lastName,
      'phoneNumber': user.phoneNumber,
      'profileImageUrl': user.profileImageUrl,
      'isAdmin': user.isAdmin,
      'isActive': user.isActive,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  void clearError() {
    _errorMessage = '';
    notifyListeners();
  }
}
