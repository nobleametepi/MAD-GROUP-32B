import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../common/widgets/custom_button.dart';
import '../../../data/models/product.dart';
import '../../../data/models/category.dart';
import '../../../data/services/product_service.dart';
import '../../../data/services/category_service.dart';
import '../controllers/product_management_controller.dart';
import '../screens/category_management_screen.dart';

class ProductManagementScreen extends StatelessWidget {
  const ProductManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Products & Categories'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textWhite,
          bottom: const TabBar(
            indicatorColor: AppColors.textWhite,
            labelColor: AppColors.textWhite,
            unselectedLabelColor: AppColors.textWhite,
            tabs: [
              Tab(
                icon: Icon(Icons.inventory),
                text: 'Products',
              ),
              Tab(
                icon: Icon(Icons.category),
                text: 'Categories',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ProductsTab(),
            CategoryManagementScreen(),
          ],
        ),
      ),
    );
  }
}

class _ProductsTab extends StatelessWidget {
  const _ProductsTab();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProductManagementController(),
      child: Consumer<ProductManagementController>(
        builder: (context, controller, child) {
          return Scaffold(
            backgroundColor: AppColors.background,
            floatingActionButton: FloatingActionButton(
              onPressed: () => controller.showAddProductDialog(context),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textWhite,
              child: const Icon(Icons.add),
            ),
            body: Column(
              children: [
                // Filter and Search Section
                _buildFilterSection(controller),

                // Products List
                Expanded(
                  child: StreamBuilder<List<ProductModel>>(
                    stream: ProductService.getProducts(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _buildErrorState(context, snapshot.error.toString(), controller);
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final products = snapshot.data ?? [];
                      final filteredProducts = controller.filterProducts(products);

                      if (filteredProducts.isEmpty) {
                        return _buildEmptyState(context, controller);
                      }

                      return RefreshIndicator(
                        onRefresh: controller.refreshProducts,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(AppSizes.defaultSpace),
                          itemCount: filteredProducts.length,
                          itemBuilder: (context, index) {
                            final product = filteredProducts[index];
                            return _ProductCard(
                              product: product,
                              controller: controller,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterSection(ProductManagementController controller) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.defaultSpace),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search Bar
          TextField(
            onChanged: controller.updateSearchQuery,
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
              ),
              filled: true,
              fillColor: AppColors.background,
            ),
          ),
          const SizedBox(height: AppSizes.spaceBtwItems),
          // Filter Chips
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All'),
                        selected: controller.selectedCategory == null,
                        onSelected: (selected) {
                          if (selected) controller.updateCategoryFilter(null);
                        },
                      ),
                      const SizedBox(width: AppSizes.sm),
                      ...controller.categories.map((category) {
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSizes.sm),
                          child: FilterChip(
                            label: Text(category.name),
                            selected: controller.selectedCategory == category.id,
                            onSelected: (selected) {
                              controller.updateCategoryFilter(
                                selected ? category.id : null,
                              );
                            },
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ProductManagementController controller) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 64,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: AppSizes.spaceBtwItems),
          Text(
            'No products found',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            'Add your first product to get started',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSizes.spaceBtwSections),
          CustomButton(
            text: 'Add Product',
            onPressed: () => controller.showAddProductDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error, ProductManagementController controller) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: AppColors.error,
          ),
          const SizedBox(height: AppSizes.spaceBtwItems),
          Text(
            'Error Loading Products',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            error,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.spaceBtwSections),
          CustomButton(
            text: 'Retry',
            onPressed: controller.refreshProducts,
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final ProductManagementController controller;

  const _ProductCard({
    required this.product,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.spaceBtwItems),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                color: AppColors.borderSecondary,
              ),
              child: product.imageUrls.isNotEmpty
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                child: Image.network(
                  product.imageUrls.first,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.image_not_supported,
                      color: AppColors.textSecondary,
                    );
                  },
                ),
              )
                  : const Icon(
                Icons.image,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSizes.md),
            // Product Info & Actions
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSizes.xs),

                  // Description (wrapped & clamped)
                  Text(
                    product.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSizes.sm),

                  // Price, Stock, Status
                  Row(
                    children: [
                      // Price
                      Text(
                        '${AppTexts.currency}${product.price.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: AppSizes.sm),

                      // Stock
                      Text(
                        'Stock: ${product.stockQuantity}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: product.stockQuantity > 0
                              ? AppColors.textSecondary
                              : AppColors.error,
                        ),
                      ),

                      const Spacer(),

                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.sm,
                          vertical: AppSizes.xs,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(product).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppSizes.borderRadiusSm),
                        ),
                        child: Text(
                          _getStatusText(product),
                          style: TextStyle(
                            color: _getStatusColor(product),
                            fontSize: AppSizes.fontSizeXs,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSizes.sm),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => controller.showEditProductDialog(context, product),
                        color: AppColors.primary,
                        tooltip: 'Edit',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => controller.showDeleteConfirmation(context, product),
                        color: AppColors.error,
                        tooltip: 'Delete',
                      ),
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(ProductModel product) {
    if (!product.isActive) return AppColors.error;
    if (product.stockQuantity == 0) return AppColors.warning;
    return AppColors.success;
  }

  String _getStatusText(ProductModel product) {
    if (!product.isActive) return 'Inactive';
    if (product.stockQuantity == 0) return 'Out of Stock';
    return 'Available';
  }
}

