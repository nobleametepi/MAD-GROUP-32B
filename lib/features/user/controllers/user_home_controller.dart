import 'package:blueskies/utils/constants/images.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/product.dart';
import '../../../data/models/category.dart';

class UserHomeController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<String> _bannerImages = [];
  List<CategoryModel> _categories = [];
  List<ProductModel> _latestProducts = [];
  bool _isLoading = false;

  List<String> get bannerImages => _bannerImages;
  List<CategoryModel> get categories => _categories;
  List<ProductModel> get latestProducts => _latestProducts;
  bool get isLoading => _isLoading;

  Future<void> loadHomeData() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Load banner images (you can add these to Firebase Storage or use static URLs)
      _bannerImages = [
        AppImages.carouselImage1,
        AppImages.carouselImage2,
        AppImages.carouselImage3,
      ];

      // Load categories
      await loadCategories();

      // Load latest products (8 items)
      await loadLatestProducts();

    } catch (e) {
      print('Error loading home data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCategories() async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .orderBy('name')
          .get();

      _categories = snapshot.docs
          .map((doc) => CategoryModel.fromMap(doc.data(), doc.id))
          .toList();

    } catch (e) {
      print('Error loading categories: $e');
    }
  }

  Future<void> loadLatestProducts() async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(8)
          .get();

      _latestProducts = snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
          .toList();

    } catch (e) {
      print('Error loading latest products: $e');
    }
  }

  Future<List<ProductModel>> getProductsByCategory(String categoryId) async {
    try {
      final snapshot = await _firestore
          .collection('products')
          .where('categoryId', isEqualTo: categoryId)
          .where('isActive', isEqualTo: true)
          .orderBy('name')
          .get();

      return snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
          .toList();

    } catch (e) {
      print('Error loading products by category: $e');
      return [];
    }
  }

  Future<ProductModel?> getProductById(String productId) async {
    try {
      final doc = await _firestore
          .collection('products')
          .doc(productId)
          .get();

      if (doc.exists) {
        return ProductModel.fromMap(doc.data()!, doc.id);
      }

      return null;
    } catch (e) {
      print('Error loading product: $e');
      return null;
    }
  }
}
