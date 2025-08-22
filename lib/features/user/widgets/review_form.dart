import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/review_controller.dart';
import '../../../utils/constants.dart';

class ReviewForm extends StatelessWidget {
  const ReviewForm({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<ReviewController>(context);
    final isEditing = controller.userReview != null;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Edit Your Review' : 'Write a Review',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),

            // Rating selector
            _buildRatingSelector(context, controller),
            const SizedBox(height: 16),

            // Order selector (if multiple eligible orders)
            if (!isEditing && controller.eligibleOrderIds.length > 1)
              _buildOrderSelector(context, controller),

            // Review comment field
            _buildCommentField(context, controller),
            const SizedBox(height: 16),

            // Error message if any
            if (controller.error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  controller.error,
                  style: TextStyle(color: AppColors.error),
                ),
              ),

            // Submit button
            _buildActionButtons(context, controller, isEditing),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingSelector(BuildContext context, ReviewController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rating',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (index) {
            final rating = index + 1;
            return GestureDetector(
              onTap: () => controller.setRating(rating.toDouble()),
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(
                  controller.userRating >= rating
                      ? Icons.star
                      : Icons.star_border,
                  color: Colors.amber,
                  size: 36,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildOrderSelector(BuildContext context, ReviewController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Order',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: controller.selectedOrderId,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          items: controller.eligibleOrderIds.map((orderId) {
            return DropdownMenuItem<String>(
              value: orderId,
              child: Text('Order #${orderId.substring(0, 8)}...'),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              controller.setSelectedOrder(value);
            }
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildCommentField(BuildContext context, ReviewController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Review',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: controller.userComment,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Share your experience with this product...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
          onChanged: controller.setComment,
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    ReviewController controller,
    bool isEditing,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Delete button (only for editing)
        if (isEditing)
          OutlinedButton.icon(
            onPressed: controller.isSubmitting
                ? null
                : () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete Review'),
                        content: const Text(
                          'Are you sure you want to delete your review?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('CANCEL'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('DELETE'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await controller.deleteReview();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Review deleted successfully'),
                          ),
                        );
                      }
                    }
                  },
            icon: const Icon(Icons.delete_outline),
            label: const Text('DELETE'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
          ),

        const SizedBox(width: 16),

        // Submit button
        ElevatedButton.icon(
          onPressed: controller.isSubmitting
              ? null
              : () async {
                  final success = await controller.submitReview();
                  if (success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isEditing
                              ? 'Review updated successfully'
                              : 'Review submitted successfully',
                        ),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
          icon: const Icon(Icons.send),
          label: Text(isEditing ? 'UPDATE' : 'SUBMIT'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }
}
