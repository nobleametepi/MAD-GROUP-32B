import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review.dart';
import '../models/order.dart';
import './product_service.dart';

class ReviewService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'reviews';

  // Get all reviews for a product
  static Stream<List<ReviewModel>> getProductReviews(String productId) {
    return _firestore
        .collection(_collection)
        .where('productId', isEqualTo: productId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ReviewModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Add a review for a product
  static Future<bool> addReview({
    required String productId,
    required String userId,
    required String userName,
    required String userAvatar,
    required double rating,
    required String comment,
    required String orderId,
  }) async {
    try {
      // Create a new review document
      DocumentReference reviewRef = await _firestore.collection(_collection).add({
        'productId': productId,
        'userId': userId,
        'userName': userName,
        'userAvatar': userAvatar,
        'rating': rating,
        'comment': comment,
        'createdAt': FieldValue.serverTimestamp(),
        'orderId': orderId,
      });

      // Update the product's rating and review count
      await updateProductRating(productId);

      return true;
    } catch (e) {
      print('Error adding review: $e');
      return false;
    }
  }

  // Update a review
  static Future<bool> updateReview({
    required String reviewId,
    required double rating,
    required String comment,
    required String productId,
  }) async {
    try {
      await _firestore.collection(_collection).doc(reviewId).update({
        'rating': rating,
        'comment': comment,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update the product's overall rating
      await updateProductRating(productId);

      return true;
    } catch (e) {
      print('Error updating review: $e');
      return false;
    }
  }

  // Delete a review
  static Future<bool> deleteReview({
    required String reviewId,
    required String productId,
  }) async {
    try {
      await _firestore.collection(_collection).doc(reviewId).delete();

      // Update the product's overall rating
      await updateProductRating(productId);

      return true;
    } catch (e) {
      print('Error deleting review: $e');
      return false;
    }
  }

  // Check if a user is eligible to review a product
  // A user can review only if they have purchased the product and the order is delivered
  static Future<bool> canUserReviewProduct(String userId, String productId) async {
    try {
      // Check if the user has any delivered orders containing this product
      final ordersQuery = await _firestore
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: OrderStatus.delivered.name)
          .get();

      for (var orderDoc in ordersQuery.docs) {
        final orderData = orderDoc.data();
        final items = orderData['items'] as List<dynamic>;

        // Check if this order contains the product
        final hasProduct = items.any((item) => item['productId'] == productId);

        if (hasProduct) {
          // Check if user has already reviewed this product for this order
          final existingReviewQuery = await _firestore
              .collection(_collection)
              .where('userId', isEqualTo: userId)
              .where('productId', isEqualTo: productId)
              .where('orderId', isEqualTo: orderDoc.id)
              .get();

          // If no review exists for this order, user can review
          if (existingReviewQuery.docs.isEmpty) {
            return true;
          }
        }
      }

      return false;
    } catch (e) {
      print('Error checking if user can review: $e');
      return false;
    }
  }

  // Get user's existing review for a product
  static Future<ReviewModel?> getUserReviewForProduct(String userId, String productId) async {
    try {
      final reviewQuery = await _firestore
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .where('productId', isEqualTo: productId)
          .limit(1)
          .get();

      if (reviewQuery.docs.isNotEmpty) {
        return ReviewModel.fromMap(
          reviewQuery.docs.first.data(),
          reviewQuery.docs.first.id
        );
      }

      return null;
    } catch (e) {
      print('Error getting user review: $e');
      return null;
    }
  }

  // Update product's average rating and review count
  static Future<void> updateProductRating(String productId) async {
    try {
      // Get all reviews for this product
      final reviewsQuery = await _firestore
          .collection(_collection)
          .where('productId', isEqualTo: productId)
          .get();

      final reviews = reviewsQuery.docs;
      final reviewCount = reviews.length;

      double averageRating = 0;
      if (reviewCount > 0) {
        double totalRating = reviews.fold(
            0, (sum, review) => sum + (review.data()['rating'] ?? 0).toDouble());
        averageRating = totalRating / reviewCount;
      }

      // Update the product document with the new rating data
      await _firestore.collection('products').doc(productId).update({
        'rating': averageRating,
        'reviewCount': reviewCount,
      });
    } catch (e) {
      print('Error updating product rating: $e');
    }
  }

  // Get eligible orders for review (delivered orders containing the product)
  static Future<List<String>> getEligibleOrdersForReview(String userId, String productId) async {
    try {
      final ordersQuery = await _firestore
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: OrderStatus.delivered.name)
          .get();

      List<String> eligibleOrderIds = [];

      for (var orderDoc in ordersQuery.docs) {
        final orderData = orderDoc.data();
        final items = orderData['items'] as List<dynamic>;

        // Check if this order contains the product
        final hasProduct = items.any((item) => item['productId'] == productId);

        if (hasProduct) {
          // Check if user has already reviewed this product for this order
          final existingReviewQuery = await _firestore
              .collection(_collection)
              .where('userId', isEqualTo: userId)
              .where('productId', isEqualTo: productId)
              .where('orderId', isEqualTo: orderDoc.id)
              .get();

          // If no review exists for this order, it's eligible
          if (existingReviewQuery.docs.isEmpty) {
            eligibleOrderIds.add(orderDoc.id);
          }
        }
      }

      return eligibleOrderIds;
    } catch (e) {
      print('Error getting eligible orders: $e');
      return [];
    }
  }
}
