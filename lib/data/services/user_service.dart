import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class UserService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;
  static const String _collection = 'users';

  // Get all users
  static Stream<List<Map<String, dynamic>>> getAllUsers() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  ...doc.data(),
                })
            .toList());
  }

  // Get admin users
  static Stream<List<Map<String, dynamic>>> getAdminUsers() {
    return _firestore
        .collection(_collection)
        .where('isAdmin', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  ...doc.data(),
                })
            .toList());
  }

  // Get regular users
  static Stream<List<Map<String, dynamic>>> getRegularUsers() {
    return _firestore
        .collection(_collection)
        .where('isAdmin', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  ...doc.data(),
                })
            .toList());
  }

  // Get user by ID
  static Future<Map<String, dynamic>?> getUserById(String id) async {
    try {
      DocumentSnapshot doc = await _firestore.collection(_collection).doc(id).get();
      if (doc.exists) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }
      return null;
    } catch (e) {
      throw 'Error fetching user: $e';
    }
  }

  // Update user profile
  static Future<void> updateUserProfile({
    required String userId,
    String? firstName,
    String? lastName,
    String? phoneNumber,
    File? profileImage,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (firstName != null) updateData['firstName'] = firstName;
      if (lastName != null) updateData['lastName'] = lastName;
      if (phoneNumber != null) updateData['phoneNumber'] = phoneNumber;

      // Upload profile image if provided
      if (profileImage != null) {
        String imageUrl = await _uploadProfileImage(profileImage, userId);
        updateData['profileImageUrl'] = imageUrl;
      }

      await _firestore.collection(_collection).doc(userId).update(updateData);
    } catch (e) {
      throw 'Error updating user profile: $e';
    }
  }

  // Toggle user admin status
  static Future<void> toggleUserAdminStatus(String userId, bool isAdmin) async {
    try {
      await _firestore.collection(_collection).doc(userId).update({
        'isAdmin': isAdmin,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Error updating user admin status: $e';
    }
  }

  // Delete user (soft delete by deactivating)
  static Future<void> deactivateUser(String userId) async {
    try {
      await _firestore.collection(_collection).doc(userId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Error deactivating user: $e';
    }
  }

  // Reactivate user
  static Future<void> reactivateUser(String userId) async {
    try {
      await _firestore.collection(_collection).doc(userId).update({
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Error reactivating user: $e';
    }
  }

  // Search users
  static Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      QuerySnapshot snapshot = await _firestore.collection(_collection).get();

      List<Map<String, dynamic>> users = snapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data() as Map<String, dynamic>,
              })
          .where((user) {
            String searchQuery = query.toLowerCase();
            String firstName = (user['firstName'] ?? '').toLowerCase();
            String lastName = (user['lastName'] ?? '').toLowerCase();
            String email = (user['email'] ?? '').toLowerCase();

            return firstName.contains(searchQuery) ||
                   lastName.contains(searchQuery) ||
                   email.contains(searchQuery);
          })
          .toList();

      return users;
    } catch (e) {
      throw 'Error searching users: $e';
    }
  }

  // Upload profile image to Firebase Storage
  static Future<String> _uploadProfileImage(File imageFile, String userId) async {
    try {
      String fileName = 'profile_images/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference ref = _storage.ref().child(fileName);

      UploadTask uploadTask = ref.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw 'Error uploading profile image: $e';
    }
  }

  // Delete profile image from storage
  static Future<void> deleteProfileImage(String imageUrl) async {
    try {
      if (imageUrl.isNotEmpty && imageUrl.contains('firebase')) {
        Reference ref = _storage.refFromURL(imageUrl);
        await ref.delete();
      }
    } catch (e) {
      print('Warning: Could not delete profile image: $e');
    }
  }

  // Get users analytics
  static Future<Map<String, dynamic>> getUsersAnalytics() async {
    try {
      DateTime now = DateTime.now();
      DateTime startOfMonth = DateTime(now.year, now.month, 1);

      // Total users
      QuerySnapshot totalUsersSnapshot = await _firestore.collection(_collection).get();

      // New users this month
      QuerySnapshot newUsersSnapshot = await _firestore
          .collection(_collection)
          .where('createdAt', isGreaterThanOrEqualTo: startOfMonth)
          .get();

      // Admin users
      QuerySnapshot adminUsersSnapshot = await _firestore
          .collection(_collection)
          .where('isAdmin', isEqualTo: true)
          .get();

      // Active users
      QuerySnapshot activeUsersSnapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();

      return {
        'totalUsers': totalUsersSnapshot.docs.length,
        'newUsersThisMonth': newUsersSnapshot.docs.length,
        'adminUsers': adminUsersSnapshot.docs.length,
        'activeUsers': activeUsersSnapshot.docs.length,
        'inactiveUsers': totalUsersSnapshot.docs.length - activeUsersSnapshot.docs.length,
      };
    } catch (e) {
      return {
        'totalUsers': 0,
        'newUsersThisMonth': 0,
        'adminUsers': 0,
        'activeUsers': 0,
        'inactiveUsers': 0,
      };
    }
  }

  // Get total users count
  static Future<int> getTotalUsersCount() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection(_collection).get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Get active users count
  static Future<int> getActiveUsersCount() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Get user registration data for charts
  static Future<List<Map<String, dynamic>>> getUserRegistrationData(int months) async {
    try {
      List<Map<String, dynamic>> registrationData = [];
      DateTime now = DateTime.now();

      for (int i = months - 1; i >= 0; i--) {
        DateTime monthStart = DateTime(now.year, now.month - i, 1);
        DateTime monthEnd = DateTime(now.year, now.month - i + 1, 0);

        QuerySnapshot snapshot = await _firestore
            .collection(_collection)
            .where('createdAt', isGreaterThanOrEqualTo: monthStart)
            .where('createdAt', isLessThanOrEqualTo: monthEnd)
            .get();

        registrationData.add({
          'month': monthStart,
          'registrations': snapshot.docs.length,
        });
      }

      return registrationData;
    } catch (e) {
      return [];
    }
  }

  // Get recent users
  static Future<List<Map<String, dynamic>>> getRecentUsers({int limit = 10}) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data() as Map<String, dynamic>,
              })
          .toList();
    } catch (e) {
      return [];
    }
  }
}
