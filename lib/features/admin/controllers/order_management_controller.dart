import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../data/models/order.dart';
import '../../../data/services/order_service.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../common/widgets/custom_text_field.dart';
import '../../../common/widgets/custom_button.dart';

class OrderManagementController extends ChangeNotifier {
  OrderStatus? _selectedStatus;
  bool _isLoading = false;

  OrderStatus? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;

  // Set status filter
  void setStatusFilter(OrderStatus? status) {
    _selectedStatus = status;
    notifyListeners();
  }

  // Get orders stream based on filter
  Stream<List<OrderModel>> getOrdersStream() {
    if (_selectedStatus == null) {
      return OrderService.getAllOrders();
    } else {
      return OrderService.getOrdersByStatus(_selectedStatus!);
    }
  }

  // Show order details dialog
  Future<void> showOrderDetails(BuildContext context, OrderModel order) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Order #${order.id.substring(0, 8).toUpperCase()}'),
        content: SizedBox(
          width: double.maxFinite,
          height: MediaQuery.of(context).size.height * 0.6,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Customer Information
                _buildSectionTitle(context, 'Customer Information'),
                _buildInfoRow(context, 'Name', order.userName),
                _buildInfoRow(context, 'Email', order.userEmail),
                _buildInfoRow(context, 'Phone', order.phoneNumber),

                const SizedBox(height: AppSizes.lg),

                // Order Information
                _buildSectionTitle(context, 'Order Information'),
                _buildInfoRow(context, 'Order Date', _formatDate(order.orderDate)),
                _buildInfoRow(context, 'Status', order.status.displayName),
                if (order.trackingNumber != null)
                  _buildInfoRow(context, 'Tracking Number', order.trackingNumber!),

                const SizedBox(height: AppSizes.lg),

                // Shipping Address
                _buildSectionTitle(context, 'Shipping Address'),
                Text(
                  order.shippingAddress,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),

                const SizedBox(height: AppSizes.lg),

                // Order Items
                _buildSectionTitle(context, 'Order Items'),
                ...order.items.map((item) => _buildOrderItem(context, item)),

                const SizedBox(height: AppSizes.lg),

                // Order Summary
                _buildSectionTitle(context, 'Order Summary'),
                _buildSummaryRow(context, 'Subtotal', order.subtotal),
                _buildSummaryRow(context, 'Shipping', order.shipping),
                _buildSummaryRow(context, 'Tax', order.tax),
                const Divider(),
                _buildSummaryRow(context, 'Total', order.total, isTotal: true),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppTexts.ok),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(BuildContext context, OrderItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.sm),
      padding: const EdgeInsets.all(AppSizes.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.cardRadiusXs),
            child: Image.network(
              item.productImage,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 50,
                  height: 50,
                  color: AppColors.primary.withOpacity(0.1),
                  child: Icon(
                    Icons.image,
                    color: AppColors.primary,
                    size: 24,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Qty: ${item.quantity} × ${AppTexts.currency}${item.price.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${AppTexts.currency}${item.totalPrice.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.priceText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(BuildContext context, String label, double amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '${AppTexts.currency}${amount.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isTotal ? AppColors.priceText : AppColors.textPrimary,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // Show update status dialog
  Future<void> showUpdateStatusDialog(BuildContext context, OrderModel order) async {
    OrderStatus? selectedStatus = order.status;
    final trackingController = TextEditingController(text: order.trackingNumber ?? '');

    return showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(AppTexts.updateOrderStatus),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Current Status
              Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                ),
                child: Row(
                  children: [
                    Text(
                      'Current Status: ',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.sm,
                        vertical: AppSizes.xs,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(order.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppSizes.cardRadiusXs),
                      ),
                      child: Text(
                        order.status.displayName,
                        style: TextStyle(
                          color: _getStatusColor(order.status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSizes.lg),

              // New Status Dropdown
              DropdownButtonFormField<OrderStatus>(
                value: selectedStatus,
                decoration: InputDecoration(
                  labelText: 'New Status',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                  ),
                ),
                items: OrderStatus.values.map((status) {
                  return DropdownMenuItem<OrderStatus>(
                    value: status,
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _getStatusColor(status),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSizes.sm),
                        Text(status.displayName),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedStatus = value;
                  });
                },
              ),

              const SizedBox(height: AppSizes.lg),

              // Tracking Number (if shipped)
              if (selectedStatus == OrderStatus.shipped)
                CustomTextField(
                  controller: trackingController,
                  labelText: 'Tracking Number',
                  hintText: 'Enter tracking number',
                  prefixIcon: const Icon(Icons.local_shipping),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppTexts.cancel),
            ),
            CustomButton(
              text: AppTexts.update,
              onPressed: _isLoading ? null : () async {
                if (selectedStatus != null) {
                  await _updateOrderStatus(
                    context,
                    order.id,
                    selectedStatus!,
                    selectedStatus == OrderStatus.shipped ? trackingController.text.trim() : null,
                  );
                }
              },
              isLoading: _isLoading,
              width: 100,
            ),
          ],
        ),
      ),
    );
  }

  // Update order status
  Future<void> _updateOrderStatus(
    BuildContext context,
    String orderId,
    OrderStatus newStatus,
    String? trackingNumber,
  ) async {
    _setLoading(true);

    try {
      await OrderService.updateOrderStatus(
        orderId: orderId,
        newStatus: newStatus,
        trackingNumber: trackingNumber,
      );

      Navigator.of(context).pop();
      _showToast(AppTexts.orderUpdated, isSuccess: true);
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  // Show cancel confirmation dialog
  Future<void> showCancelConfirmation(BuildContext context, OrderModel order) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Order'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to cancel this order?'),
            const SizedBox(height: AppSizes.sm),
            Text(
              'This action cannot be undone.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.error,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppTexts.cancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _cancelOrder(order.id);
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );
  }

  // Cancel order
  Future<void> _cancelOrder(String orderId) async {
    try {
      await OrderService.cancelOrder(orderId);
      _showToast('Order cancelled successfully', isSuccess: true);
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
    }
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.processing:
        return AppColors.info;
      case OrderStatus.shipped:
        return AppColors.primary;
      case OrderStatus.delivered:
        return AppColors.success;
      case OrderStatus.cancelled:
        return AppColors.error;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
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
