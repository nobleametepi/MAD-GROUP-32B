import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/product.dart';

class ProductService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;
  static const String _collection = 'products';

  // Get all products
  static Stream<List<ProductModel>> getProducts() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get active products only
  static Stream<List<ProductModel>> getActiveProducts() {
    return _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get products by category
  static Stream<List<ProductModel>> getProductsByCategory(String categoryId) {
    return _firestore
        .collection(_collection)
        .where('categoryId', isEqualTo: categoryId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get featured products
  static Stream<List<ProductModel>> getFeaturedProducts() {
    return _firestore
        .collection(_collection)
        .where('isFeatured', isEqualTo: true)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get low stock products
  static Stream<List<ProductModel>> getLowStockProducts() {
    return _firestore
        .collection(_collection)
        .where('stockQuantity', isLessThanOrEqualTo: 10)
        .where('stockQuantity', isGreaterThan: 0)
        .where('isActive', isEqualTo: true)
        .orderBy('stockQuantity', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get out of stock products
  static Stream<List<ProductModel>> getOutOfStockProducts() {
    return _firestore
        .collection(_collection)
        .where('stockQuantity', isEqualTo: 0)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Get product by ID
  static Future<ProductModel?> getProductById(String id) async {
    try {
      DocumentSnapshot doc = await _firestore.collection(_collection).doc(id).get();
      if (doc.exists) {
        return ProductModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      throw 'Error fetching product: $e';
    }
  }

  // Create new product
  static Future<String> createProduct({
    required String name,
    required String description,
    required double price,
    required int stockQuantity,
    required String categoryId,
    required List<File> imageFiles,
    bool isFeatured = false,
  }) async {
    try {
      List<String> imageUrls = [];

      // Upload product images
      if (imageFiles.isNotEmpty) {
        imageUrls = await _uploadProductImages(imageFiles, name);
      }

      // Create product document
      DocumentReference docRef = await _firestore.collection(_collection).add({
        'name': name,
        'description': description,
        'price': price,
        'stockQuantity': stockQuantity,
        'categoryId': categoryId,
        'imageUrls': imageUrls,
        'isFeatured': isFeatured,
        'isActive': true,
        'rating': 0.0,
        'reviewCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return docRef.id;
    } catch (e) {
      throw 'Error creating product: $e';
    }
  }

  // Update product
  static Future<void> updateProduct({
    required String id,
    required String name,
    required String description,
    required double price,
    required int stockQuantity,
    required String categoryId,
    List<File>? newImageFiles,
    bool? isFeatured,
    bool? isActive,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        'name': name,
        'description': description,
        'price': price,
        'stockQuantity': stockQuantity,
        'categoryId': categoryId,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Upload new images if provided
      if (newImageFiles != null && newImageFiles.isNotEmpty) {
        List<String> newImageUrls = await _uploadProductImages(newImageFiles, name);
        updateData['imageUrls'] = newImageUrls;
      }

      if (isFeatured != null) {
        updateData['isFeatured'] = isFeatured;
      }

      if (isActive != null) {
        updateData['isActive'] = isActive;
      }

      await _firestore.collection(_collection).doc(id).update(updateData);
    } catch (e) {
      throw 'Error updating product: $e';
    }
  }

  // Update product stock
  static Future<void> updateProductStock(String id, int newStock) async {
    try {
      await _firestore.collection(_collection).doc(id).update({
        'stockQuantity': newStock,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Error updating product stock: $e';
    }
  }

  // Toggle product featured status
  static Future<void> toggleProductFeatured(String id, bool isFeatured) async {
    try {
      await _firestore.collection(_collection).doc(id).update({
        'isFeatured': isFeatured,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Error updating product featured status: $e';
    }
  }

  // Toggle product active status
  static Future<void> toggleProductStatus(String id, bool isActive) async {
    try {
      await _firestore.collection(_collection).doc(id).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Error updating product status: $e';
    }
  }

  // Delete product
  static Future<void> deleteProduct(String id) async {
    try {
      // Get product data to delete images
      DocumentSnapshot productDoc = await _firestore.collection(_collection).doc(id).get();
      if (productDoc.exists) {
        ProductModel product = ProductModel.fromMap(
          productDoc.data() as Map<String, dynamic>,
          productDoc.id,
        );

        // Delete images from storage
        for (String imageUrl in product.imageUrls) {
          await _deleteImageFromStorage(imageUrl);
        }
      }

      // Delete product document
      await _firestore.collection(_collection).doc(id).delete();
    } catch (e) {
      throw 'Error deleting product: $e';
    }
  }

  // Search products
  static Future<List<ProductModel>> searchProducts(String query) async {
    try {
      // Note: Firestore doesn't support full-text search natively
      // This is a basic implementation using array-contains
      // For production, consider using Algolia or Elasticsearch
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();

      List<ProductModel> products = snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .where((product) =>
              product.name.toLowerCase().contains(query.toLowerCase()) ||
              product.description.toLowerCase().contains(query.toLowerCase()))
          .toList();

      return products;
    } catch (e) {
      throw 'Error searching products: $e';
    }
  }

  // Upload product images to Firebase Storage
  static Future<List<String>> _uploadProductImages(List<File> imageFiles, String productName) async {
    try {
      List<String> imageUrls = [];
      String folderName = 'products/${productName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';

      for (int i = 0; i < imageFiles.length; i++) {
        String fileName = '$folderName/image_$i.jpg';
        Reference ref = _storage.ref().child(fileName);

        UploadTask uploadTask = ref.putFile(imageFiles[i]);
        TaskSnapshot snapshot = await uploadTask;

        String downloadUrl = await snapshot.ref.getDownloadURL();
        imageUrls.add(downloadUrl);
      }

      return imageUrls;
    } catch (e) {
      throw 'Error uploading product images: $e';
    }
  }

  // Delete image from Firebase Storage
  static Future<void> _deleteImageFromStorage(String imageUrl) async {
    try {
      if (imageUrl.isNotEmpty && imageUrl.contains('firebase')) {
        Reference ref = _storage.refFromURL(imageUrl);
        await ref.delete();
      }
    } catch (e) {
      print('Warning: Could not delete image from storage: $e');
    }
  }

  // Get products count
  static Future<int> getProductsCount() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection(_collection).get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Get active products count
  static Future<int> getActiveProductsCount() async {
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

  // Get low stock count
  static Future<int> getLowStockCount() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .where('stockQuantity', isLessThanOrEqualTo: 10)
          .where('stockQuantity', isGreaterThan: 0)
          .where('isActive', isEqualTo: true)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Get total inventory value
  static Future<double> getTotalInventoryValue() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();

      double totalValue = 0.0;
      for (var doc in snapshot.docs) {
        ProductModel product = ProductModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
        totalValue += (product.price * product.stockQuantity);
      }

      return totalValue;
    } catch (e) {
      return 0.0;
    }
  }
}
