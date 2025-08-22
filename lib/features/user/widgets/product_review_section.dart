import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/review_controller.dart';
import '../../../data/models/review.dart';
import '../../../utils/constants.dart';
import 'review_form.dart';
import 'review_list.dart';

class ProductReviewSection extends StatelessWidget {
  final String productId;

  const ProductReviewSection({
    super.key,
    required this.productId,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ReviewController(productId: productId),
      child: _ProductReviewContent(),
    );
  }
}

class _ProductReviewContent extends StatefulWidget {
  @override
  State<_ProductReviewContent> createState() => _ProductReviewContentState();
}

class _ProductReviewContentState extends State<_ProductReviewContent> {
  bool _isReviewFormExpanded = false;

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<ReviewController>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section title with average rating
        _buildReviewHeader(context, controller),

        const SizedBox(height: 16),

        // Rating statistics
        if (!controller.isLoading && controller.reviewCount > 0)
          _buildRatingStats(context, controller),

        const SizedBox(height: 16),

        // Review Form Button (if eligible to review)
        if (controller.canUserReview || controller.userReview != null)
          _buildReviewButton(context, controller),

        // Collapsible Review Form
        if ((controller.canUserReview || controller.userReview != null) && _isReviewFormExpanded)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: ReviewForm(),
          ),

        const SizedBox(height: 16),

        // Divider before review list
        const Divider(),

        const SizedBox(height: 8),

        // Review list
        ReviewList(),
      ],
    );
  }

  Widget _buildReviewButton(BuildContext context, ReviewController controller) {
    final isEditing = controller.userReview != null;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ElevatedButton.icon(
        onPressed: () {
          setState(() {
            _isReviewFormExpanded = !_isReviewFormExpanded;
          });
        },
        icon: Icon(_isReviewFormExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isEditing ? Icons.edit : Icons.rate_review, size: 20),
            const SizedBox(width: 8),
            Text(_isReviewFormExpanded
                ? 'Hide Review Form'
                : isEditing
                    ? 'Edit Your Review'
                    : 'Write a Review'),
          ],
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: isEditing ? Colors.amber : AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildReviewHeader(BuildContext context, ReviewController controller) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [

        if (!controller.isLoading)
          Row(
            children: [
              const Icon(Icons.star, color: Colors.amber),
              const SizedBox(width: 4),
              Text(
                controller.averageRating.toStringAsFixed(1),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '(${controller.reviewCount})',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          )
        else
          const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    );
  }

  Widget _buildRatingStats(BuildContext context, ReviewController controller) {
    // Count reviews by rating
    Map<int, int> ratingCounts = {};
    for (int i = 5; i >= 1; i--) {
      ratingCounts[i] = controller.reviews
          .where((review) => review.rating >= i && review.rating < i + 1)
          .length;
    }

    return Row(
      children: [
        // Rating bars
        Expanded(
          flex: 3,
          child: Column(
            children: [
              for (int i = 5; i >= 1; i--)
                _buildRatingBar(
                  context,
                  i,
                  ratingCounts[i] ?? 0,
                  controller.reviewCount,
                ),
            ],
          ),
        ),

        // Summary
        Expanded(
          flex: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                controller.averageRating.toStringAsFixed(1),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'out of 5',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '${controller.reviewCount} reviews',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRatingBar(
    BuildContext context,
    int rating,
    int count,
    int total,
  ) {
    double percentage = total > 0 ? count / total : 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            '$rating',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(width: 4),
          const Icon(Icons.star, color: Colors.amber, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Stack(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.borderSecondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: percentage,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 24,
            child: Text(
              count.toString(),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
