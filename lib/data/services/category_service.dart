import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/category.dart';

class CategoryService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;
  static const String _collection = 'categories';

  // Get all categories
  static Stream<List<CategoryModel>> getCategories() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CategoryModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get active categories only
  static Stream<List<CategoryModel>> getActiveCategories() {
    return _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CategoryModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get category by ID
  static Future<CategoryModel?> getCategoryById(String id) async {
    try {
      DocumentSnapshot doc = await _firestore.collection(_collection).doc(id).get();
      if (doc.exists) {
        return CategoryModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      throw 'Error fetching category: $e';
    }
  }

  // Create new category
  static Future<String> createCategory({
    required String name,
    required String description,
    File? imageFile,
  }) async {
    try {
      String imageUrl = '';

      // Upload image if provided
      if (imageFile != null) {
        imageUrl = await _uploadCategoryImage(imageFile, name);
      }

      // Create category document
      DocumentReference docRef = await _firestore.collection(_collection).add({
        'name': name,
        'description': description,
        'imageUrl': imageUrl,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return docRef.id;
    } catch (e) {
      throw 'Error creating category: $e';
    }
  }

  // Update category
  static Future<void> updateCategory({
    required String id,
    required String name,
    required String description,
    File? imageFile,
    bool? isActive,
  }) async {
    try {
      String? imageUrl;

      // Upload new image if provided
      if (imageFile != null) {
        imageUrl = await _uploadCategoryImage(imageFile, name);
      }

      Map<String, dynamic> updateData = {
        'name': name,
        'description': description,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (imageUrl != null) {
        updateData['imageUrl'] = imageUrl;
      }

      if (isActive != null) {
        updateData['isActive'] = isActive;
      }

      await _firestore.collection(_collection).doc(id).update(updateData);
    } catch (e) {
      throw 'Error updating category: $e';
    }
  }

  // Toggle category active status
  static Future<void> toggleCategoryStatus(String id, bool isActive) async {
    try {
      await _firestore.collection(_collection).doc(id).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Error updating category status: $e';
    }
  }

  // Delete category
  static Future<void> deleteCategory(String id) async {
    try {
      // Check if category has products
      QuerySnapshot productsQuery = await _firestore
          .collection('products')
          .where('categoryId', isEqualTo: id)
          .limit(1)
          .get();

      if (productsQuery.docs.isNotEmpty) {
        throw 'Cannot delete category with existing products. Please move or delete products first.';
      }

      // Get category data to delete image
      DocumentSnapshot categoryDoc = await _firestore.collection(_collection).doc(id).get();
      if (categoryDoc.exists) {
        CategoryModel category = CategoryModel.fromMap(
          categoryDoc.data() as Map<String, dynamic>,
          categoryDoc.id,
        );
      }

      // Delete category document
      await _firestore.collection(_collection).doc(id).delete();
    } catch (e) {
      throw 'Error deleting category: $e';
    }
  }

  // Upload category image to Firebase Storage
  static Future<String> _uploadCategoryImage(File imageFile, String categoryName) async {
    try {
      String fileName = 'categories/${DateTime.now().millisecondsSinceEpoch}_${categoryName.replaceAll(' ', '_')}.jpg';
      Reference ref = _storage.ref().child(fileName);

      UploadTask uploadTask = ref.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw 'Error uploading image: $e';
    }
  }


  // Get categories count
  static Future<int> getCategoriesCount() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection(_collection).get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Get active categories count
  static Future<int> getActiveCategoriesCount() async {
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
}
