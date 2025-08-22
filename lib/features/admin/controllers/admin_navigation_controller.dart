import 'package:flutter/material.dart';

class AdminNavigationController extends ChangeNotifier {
  int _currentIndex = 0;
  int _lastProductsTabIndex = 0; // Track sub-tab in products section

  int get currentIndex => _currentIndex;
  int get lastProductsTabIndex => _lastProductsTabIndex;

  void navigateToTab(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  void navigateToProducts() {
    _currentIndex = 1; // Products tab
    _lastProductsTabIndex = 0; // Products list
    notifyListeners();
  }

  void navigateToAddProduct() {
    _currentIndex = 1; // Products tab
    _lastProductsTabIndex = 1; // Add product
    notifyListeners();
  }

  void navigateToCategories() {
    _currentIndex = 1; // Products tab
    _lastProductsTabIndex = 2; // Categories
    notifyListeners();
  }

  void navigateToAddCategory() {
    _currentIndex = 1; // Products tab
    _lastProductsTabIndex = 3; // Add category
    notifyListeners();
  }

  void navigateToOrders() {
    _currentIndex = 2; // Orders tab
    notifyListeners();
  }

  void navigateToAnalytics() {
    _currentIndex = 5; // Analytics tab (we'll add this)
    notifyListeners();
  }

  void setProductsSubTab(int subIndex) {
    _lastProductsTabIndex = subIndex;
    notifyListeners();
  }
}
