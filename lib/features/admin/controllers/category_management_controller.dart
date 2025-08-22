import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../data/models/category.dart';
import '../../../data/services/category_service.dart';
import '../../../utils/constants/colors.dart';

class CategoryManagementController extends ChangeNotifier {
  bool _isLoading = false;
  String _searchQuery = '';

  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  // Update search query
  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Filter categories based on search
  List<CategoryModel> filterCategories(List<CategoryModel> categories) {
    if (_searchQuery.isEmpty) {
      return categories;
    }

    return categories.where((category) {
      return category.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  // Create new category
  Future<void> createCategory(String name) async {
    _setLoading(true);

    try {
      await CategoryService.createCategory(
        name: name,
        description: '',
      );

      _showToast('Category created successfully', isSuccess: true);
    } catch (e) {
      _showToast('Error creating category: ${e.toString()}', isSuccess: false);
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Update existing category
  Future<void> updateCategory(String categoryId, String name) async {
    _setLoading(true);

    try {
      await CategoryService.updateCategory(
        id: categoryId,
        name: name,
        description: '',
      );

      _showToast('Category updated successfully', isSuccess: true);
    } catch (e) {
      _showToast('Error updating category: ${e.toString()}', isSuccess: false);
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Delete category
  Future<void> deleteCategory(String categoryId) async {
    _setLoading(true);

    try {
      await CategoryService.deleteCategory(categoryId);
      _showToast('Category deleted successfully', isSuccess: true);
    } catch (e) {
      _showToast('Error deleting category: ${e.toString()}', isSuccess: false);
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Toggle category status
  Future<void> toggleCategoryStatus(String categoryId, bool isActive) async {
    try {
      await CategoryService.toggleCategoryStatus(categoryId, isActive);
      _showToast(
        isActive ? 'Category activated' : 'Category deactivated',
        isSuccess: true,
      );
    } catch (e) {
      _showToast('Error updating category status: ${e.toString()}', isSuccess: false);
    }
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
