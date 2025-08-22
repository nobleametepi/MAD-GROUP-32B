import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/review.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/review_service.dart';

class ReviewController extends ChangeNotifier {
  final String productId;
  List<ReviewModel> reviews = [];
  bool isLoading = true;
  bool isSubmitting = false;
  String error = '';
  double averageRating = 0.0;
  int reviewCount = 0;
  bool canUserReview = false;
  List<String> eligibleOrderIds = [];
  ReviewModel? userReview;
  UserModel? currentUser;

  // Form fields
  double userRating = 0;
  String userComment = '';
  String selectedOrderId = '';

  ReviewController({required this.productId}) {
    _init();
  }

  void _init() async {
    isLoading = true;
    notifyListeners();

    try {
      // Get current user
      final auth = AuthService.currentUser;
      if (auth != null) {
        // Fetch user data from Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(auth.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          currentUser = UserModel(
            id: auth.uid,
            email: auth.email ?? '',
            firstName: userData['firstName'] ?? '',
            lastName: userData['lastName'] ?? '',
            isAdmin: userData['isAdmin'] ?? false,
          );
        }
      }

      if (currentUser != null) {
        // Check if user can review this product
        canUserReview = await ReviewService.canUserReviewProduct(
            currentUser!.id, productId);

        // Get eligible orders for review
        if (canUserReview) {
          eligibleOrderIds = await ReviewService.getEligibleOrdersForReview(
              currentUser!.id, productId);

          if (eligibleOrderIds.isNotEmpty) {
            selectedOrderId = eligibleOrderIds.first;
          }
        }

        // Check if user already has a review for this product
        userReview = await ReviewService.getUserReviewForProduct(
            currentUser!.id, productId);

        if (userReview != null) {
          userRating = userReview!.rating;
          userComment = userReview!.comment;
        }
      }

      // Set up listener for reviews
      ReviewService.getProductReviews(productId).listen((reviewsList) {
        reviews = reviewsList;

        // Calculate average rating
        if (reviews.isNotEmpty) {
          double sum = reviews.fold(
              0, (previousValue, review) => previousValue + review.rating);
          averageRating = sum / reviews.length;
          reviewCount = reviews.length;
        } else {
          averageRating = 0;
          reviewCount = 0;
        }

        isLoading = false;
        notifyListeners();
      });
    } catch (e) {
      error = 'Failed to load reviews: $e';
      isLoading = false;
      notifyListeners();
    }
  }

  void setRating(double rating) {
    userRating = rating;
    notifyListeners();
  }

  void setComment(String comment) {
    userComment = comment;
    notifyListeners();
  }

  void setSelectedOrder(String orderId) {
    selectedOrderId = orderId;
    notifyListeners();
  }

  Future<bool> submitReview() async {
    if (currentUser == null) {
      error = 'User not logged in';
      notifyListeners();
      return false;
    }

    if (userRating == 0) {
      error = 'Please select a rating';
      notifyListeners();
      return false;
    }

    if (userComment.trim().isEmpty) {
      error = 'Please enter a review comment';
      notifyListeners();
      return false;
    }

    if (selectedOrderId.isEmpty && eligibleOrderIds.isNotEmpty) {
      selectedOrderId = eligibleOrderIds.first;
    }

    if (selectedOrderId.isEmpty) {
      error = 'No eligible order found';
      notifyListeners();
      return false;
    }

    isSubmitting = true;
    notifyListeners();

    try {
      bool success;

      if (userReview != null) {
        // Update existing review
        success = await ReviewService.updateReview(
          reviewId: userReview!.id,
          rating: userRating,
          comment: userComment,
          productId: productId,
        );
      } else {
        // Add new review
        success = await ReviewService.addReview(
          productId: productId,
          userId: currentUser!.id,
          userName: currentUser!.fullName,
          userAvatar: '', // Removed profile picture reference
          rating: userRating,
          comment: userComment,
          orderId: selectedOrderId,
        );
      }

      isSubmitting = false;

      if (success) {
        // Reset form if it was a new review
        if (userReview == null) {
          userRating = 0;
          userComment = '';
          // The canUserReview flag will be updated on the next refresh
        }

        // Force refresh data
        _init();
      } else {
        error = 'Failed to submit review';
      }

      notifyListeners();
      return success;
    } catch (e) {
      isSubmitting = false;
      error = 'Error submitting review: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteReview() async {
    if (userReview == null) {
      return false;
    }

    isSubmitting = true;
    notifyListeners();

    try {
      bool success = await ReviewService.deleteReview(
        reviewId: userReview!.id,
        productId: productId,
      );

      isSubmitting = false;

      if (success) {
        userReview = null;
        userRating = 0;
        userComment = '';
        // Force refresh data
        _init();
      } else {
        error = 'Failed to delete review';
      }

      notifyListeners();
      return success;
    } catch (e) {
      isSubmitting = false;
      error = 'Error deleting review: $e';
      notifyListeners();
      return false;
    }
  }
}
