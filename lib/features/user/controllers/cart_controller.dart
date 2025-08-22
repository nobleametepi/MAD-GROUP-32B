import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../data/models/cart_item.dart';
import '../../../data/models/product.dart';

class CartController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<CartItem> _cartItems = [];
  bool _isLoading = false;

  List<CartItem> get cartItems => _cartItems;
  bool get isLoading => _isLoading;

  double get subtotal => _cartItems.fold(0, (sum, item) => sum + item.totalPrice);
  double get tax => subtotal * 0.075; // 7.5% tax
  double get shipping => subtotal > 100 ? 0 : 10; // Free shipping over GHS 100
  double get total => subtotal + tax + shipping;

  int get itemCount => _cartItems.fold(0, (sum, item) => sum + item.quantity);

  Future<void> loadCart() async {
    try {
      _isLoading = true;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) return;

      final snapshot = await _firestore
          .collection('carts')
          .doc(user.uid)
          .collection('items')
          .get();

      _cartItems = snapshot.docs
          .map((doc) => CartItem.fromMap({...doc.data(), 'id': doc.id}))
          .toList();

    } catch (e) {
      print('Error loading cart: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addToCart(ProductModel product, {int quantity = 1}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      // Check if item already exists in cart
      final existingItemIndex = _cartItems.indexWhere(
        (item) => item.productId == product.id,
      );

      if (existingItemIndex != -1) {
        // Update existing item quantity
        await updateQuantity(
          _cartItems[existingItemIndex].id,
          _cartItems[existingItemIndex].quantity + quantity,
        );
      } else {
        // Add new item to cart
        final cartItem = CartItem(
          id: '',
          productId: product.id,
          productName: product.name,
          productImage: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
          price: product.price,
          quantity: quantity,
          category: product.categoryId,
        );

        final docRef = await _firestore
            .collection('carts')
            .doc(user.uid)
            .collection('items')
            .add(cartItem.toMap());

        _cartItems.add(cartItem.copyWith(id: docRef.id));
        notifyListeners();
      }

    } catch (e) {
      print('Error adding to cart: $e');
    }
  }

  Future<void> updateQuantity(String itemId, int newQuantity) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      if (newQuantity <= 0) {
        await removeFromCart(itemId);
        return;
      }

      await _firestore
          .collection('carts')
          .doc(user.uid)
          .collection('items')
          .doc(itemId)
          .update({'quantity': newQuantity});

      final itemIndex = _cartItems.indexWhere((item) => item.id == itemId);
      if (itemIndex != -1) {
        _cartItems[itemIndex].quantity = newQuantity;
        notifyListeners();
      }

    } catch (e) {
      print('Error updating quantity: $e');
    }
  }

  Future<void> removeFromCart(String itemId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      await _firestore
          .collection('carts')
          .doc(user.uid)
          .collection('items')
          .doc(itemId)
          .delete();

      _cartItems.removeWhere((item) => item.id == itemId);
      notifyListeners();

    } catch (e) {
      print('Error removing from cart: $e');
    }
  }

  Future<void> clearCart() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final batch = _firestore.batch();
      final cartItems = await _firestore
          .collection('carts')
          .doc(user.uid)
          .collection('items')
          .get();

      for (final doc in cartItems.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      _cartItems.clear();
      notifyListeners();

    } catch (e) {
      print('Error clearing cart: $e');
    }
  }
}
