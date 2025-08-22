import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'dart:io';
import '../../../data/models/product.dart';
import '../../../data/models/category.dart';
import '../../../data/services/product_service.dart';
import '../../../data/services/category_service.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../common/widgets/custom_text_field.dart';
import '../../../common/widgets/custom_button.dart';

enum ProductFilter {
  all,
  active,
  inactive,
  lowStock,
  outOfStock,
  featured,
}

class ProductManagementController extends ChangeNotifier {
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoading = false;
  List<File> _selectedImages = [];
  String _searchQuery = '';
  ProductFilter _selectedFilter = ProductFilter.all;
  String? _selectedCategory;
  List<CategoryModel> _categories = [];

  bool get isLoading => _isLoading;
  List<File> get selectedImages => _selectedImages;
  String get searchQuery => _searchQuery;
  ProductFilter get selectedFilter => _selectedFilter;
  String? get selectedCategory => _selectedCategory;
  List<CategoryModel> get categories => _categories;

  ProductManagementController() {
    _loadCategories();
  }

  // Load categories
  Future<void> _loadCategories() async {
    try {
      final categoryStream = CategoryService.getCategories();
      categoryStream.listen((categories) {
        _categories = categories;
        notifyListeners();
      });
    } catch (e) {
      debugPrint('Error loading categories: $e');
    }
  }

  // Update search query
  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Update category filter
  void updateCategoryFilter(String? categoryId) {
    _selectedCategory = categoryId;
    notifyListeners();
  }

  // Set filter
  void setFilter(ProductFilter filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  // Filter products based on search and category
  List<ProductModel> filterProducts(List<ProductModel> products) {
    List<ProductModel> filtered = products;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((product) {
        return product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               product.description.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Apply category filter
    if (_selectedCategory != null) {
      filtered = filtered.where((product) {
        return product.categoryId == _selectedCategory;
      }).toList();
    }

    // Apply other filters
    switch (_selectedFilter) {
      case ProductFilter.active:
        filtered = filtered.where((product) => product.isActive).toList();
        break;
      case ProductFilter.inactive:
        filtered = filtered.where((product) => !product.isActive).toList();
        break;
      case ProductFilter.lowStock:
        filtered = filtered.where((product) => product.stockQuantity > 0 && product.stockQuantity <= 10).toList();
        break;
      case ProductFilter.outOfStock:
        filtered = filtered.where((product) => product.stockQuantity == 0).toList();
        break;
      case ProductFilter.featured:
        filtered = filtered.where((product) => product.isFeatured).toList();
        break;
      case ProductFilter.all:
      default:
        break;
    }

    return filtered;
  }

  // Refresh products
  Future<void> refreshProducts() async {
    notifyListeners();
  }

  // Show add product bottom sheet
  Future<void> showAddProductDialog(BuildContext context) async {
    _selectedImages.clear();
    await _showProductBottomSheet(context, null);
  }

  // Show edit product bottom sheet
  Future<void> showEditProductDialog(BuildContext context, ProductModel product) async {
    _selectedImages.clear();
    await _showProductBottomSheet(context, product);
  }

  // Common bottom sheet for add/edit product
  Future<void> _showProductBottomSheet(BuildContext context, ProductModel? product) async {
    final isEdit = product != null;
    final nameController = TextEditingController(text: product?.name ?? '');
    final descriptionController = TextEditingController(text: product?.description ?? '');
    final priceController = TextEditingController(text: product?.price.toString() ?? '');
    final stockController = TextEditingController(text: product?.stockQuantity.toString() ?? '');
    final formKey = GlobalKey<FormState>();

    String? selectedCategoryId = product?.categoryId;
    bool isFeatured = product?.isFeatured ?? false;
    bool isLoading = false;

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.9,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppSizes.cardRadiusLg),
            topRight: Radius.circular(AppSizes.cardRadiusLg),
          ),
        ),
        child: StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              // Bottom sheet handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  color: AppColors.borderSecondary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.all(AppSizes.lg),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEdit ? 'Edit Product' : 'Add Product',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSizes.lg),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Product Images Section
                        _buildImageSection(setState, product),

                        const SizedBox(height: AppSizes.spaceBtwItems),

                        // Product Name Field
                        TextFormField(
                          controller: nameController,
                          decoration: InputDecoration(
                            labelText: 'Product Name',
                            hintText: 'Enter product name',
                            prefixIcon: const Icon(Icons.inventory_2),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Product name is required';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: AppSizes.spaceBtwItems),

                        // Product Description Field
                        TextFormField(
                          controller: descriptionController,
                          decoration: InputDecoration(
                            labelText: 'Product Description',
                            hintText: 'Enter description',
                            prefixIcon: const Icon(Icons.description),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                            ),
                          ),
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Description is required';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: AppSizes.spaceBtwItems),

                        // Price and Stock Row
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: priceController,
                                decoration: InputDecoration(
                                  labelText: 'Price (₵)',
                                  hintText: 'Enter price in Ghana Cedis',
                                  prefixIcon: const Icon(Icons.attach_money),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                                  ),
                                ),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Price is required';
                                  }
                                  if (double.tryParse(value) == null || double.parse(value) <= 0) {
                                    return 'Enter a valid price';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppSizes.sm),
                            Expanded(
                              child: TextFormField(
                                controller: stockController,
                                decoration: InputDecoration(
                                  labelText: 'Stock Quantity',
                                  hintText: 'Enter stock quantity',
                                  prefixIcon: const Icon(Icons.inventory),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                                  ),
                                ),
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Stock is required';
                                  }
                                  if (int.tryParse(value) == null || int.parse(value) < 0) {
                                    return 'Enter valid stock';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: AppSizes.spaceBtwItems),

                        // Category Selection
                        StreamBuilder<List<CategoryModel>>(
                          stream: CategoryService.getActiveCategories(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return Container(
                                height: 56,
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.border),
                                  borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                                ),
                                child: const Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      ),
                                      SizedBox(width: 8),
                                      Text('Loading categories...'),
                                    ],
                                  ),
                                ),
                              );
                            }

                            if (snapshot.hasError) {
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.error),
                                  borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                                ),
                                child: Text(
                                  'Error loading categories: ${snapshot.error}',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              );
                            }

                            final categories = snapshot.data ?? [];

                            if (categories.isEmpty) {
                              return Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.warning),
                                      borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                                      color: AppColors.warning.withValues(alpha: 0.1),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.warning, color: AppColors.warning),
                                        const SizedBox(width: 8),
                                        const Expanded(
                                          child: Text('No categories found. Create a category first.'),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      // Navigate to categories tab - this will be handled by the parent
                                    },
                                    icon: const Icon(Icons.add),
                                    label: const Text('Create Category'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.secondary,
                                      foregroundColor: AppColors.textWhite,
                                    ),
                                  ),
                                ],
                              );
                            }

                            return DropdownButtonFormField<String>(
                              value: selectedCategoryId,
                              decoration: InputDecoration(
                                labelText: 'Product Category',
                                prefixIcon: const Icon(Icons.category),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(AppSizes.inputFieldRadius),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSizes.md,
                                  vertical: AppSizes.md,
                                ),
                              ),
                              items: categories.map((category) {
                                return DropdownMenuItem<String>(
                                  value: category.id,
                                  child: Text(category.name),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedCategoryId = value;
                                });
                              },
                              validator: (value) {
                                if (value == null) {
                                  return 'Category is required';
                                }
                                return null;
                              },
                            );
                          },
                        ),

                        const SizedBox(height: AppSizes.spaceBtwItems),

                        // Featured Product Checkbox
                        Row(
                          children: [
                            Checkbox(
                              value: isFeatured,
                              onChanged: (value) {
                                setState(() {
                                  isFeatured = value ?? false;
                                });
                              },
                              activeColor: AppColors.primary,
                            ),
                            const Expanded(
                              child: Text('Mark as Featured Product'),
                            ),
                          ],
                        ),

                        const SizedBox(height: AppSizes.spaceBtwSections),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom action buttons
              Container(
                padding: const EdgeInsets.all(AppSizes.lg),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.borderSecondary),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: isLoading ? null : () {
                          Navigator.of(context).pop();
                          _selectedImages.clear();
                        },
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : () async {
                          if (formKey.currentState!.validate()) {
                            setState(() {
                              isLoading = true;
                            });

                            try {
                              await _saveProduct(
                                context,
                                product,
                                nameController.text.trim(),
                                descriptionController.text.trim(),
                                double.parse(priceController.text),
                                int.parse(stockController.text),
                                selectedCategoryId!,
                                isFeatured,
                              );
                            } catch (e) {
                              _showToast(e.toString(), isSuccess: false);
                            } finally {
                              setState(() {
                                isLoading = false;
                              });
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textWhite,
                          padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.textWhite),
                                ),
                              )
                            : Text(isEdit ? 'Update Product' : 'Create Product'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(StateSetter setState, ProductModel? product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppTexts.productImages,
          style: TextStyle(
            fontSize: AppSizes.fontSizeLg,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSizes.sm),

        // Selected Images Display
        if (_selectedImages.isNotEmpty || (product?.imageUrls.isNotEmpty == true && _selectedImages.isEmpty))
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.isNotEmpty
                  ? _selectedImages.length
                  : product?.imageUrls.length ?? 0,
              itemBuilder: (context, index) {
                if (_selectedImages.isNotEmpty) {
                  return Container(
                    width: 100,
                    margin: const EdgeInsets.only(right: AppSizes.sm),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                          child: Image.file(
                            _selectedImages[index],
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedImages.removeAt(index);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 16,
                                color: AppColors.textWhite,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                } else {
                  return Container(
                    width: 100,
                    margin: const EdgeInsets.only(right: AppSizes.sm),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                      child: Image.network(
                        product!.imageUrls[index],
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: AppColors.primary.withOpacity(0.1),
                            child: Icon(
                              Icons.image,
                              color: AppColors.primary,
                            ),
                          );
                        },
                      ),
                    ),
                  );
                }
              },
            ),
          ),

        const SizedBox(height: AppSizes.sm),

        // Add Images Button
        GestureDetector(
          onTap: () => _pickImages(setState),
          child: Container(
            height: 100,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
              border: Border.all(
                color: AppColors.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate,
                  size: 32,
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppSizes.sm),
                Text(
                  _selectedImages.isEmpty ? AppTexts.selectImage : 'Add More Images',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Pick multiple images
  Future<void> _pickImages(StateSetter setState) async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage(
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images.map((image) => File(image.path)));
        });
        notifyListeners();
      }
    } catch (e) {
      _showToast('Error selecting images: $e', isSuccess: false);
    }
  }

  // Save product (create or update)
  Future<void> _saveProduct(
    BuildContext context,
    ProductModel? product,
    String name,
    String description,
    double price,
    int stock,
    String categoryId,
    bool isFeatured,
  ) async {
    _setLoading(true);

    try {
      if (product == null) {
        // Create new product
        await ProductService.createProduct(
          name: name,
          description: description,
          price: price,
          stockQuantity: stock,
          categoryId: categoryId,
          imageFiles: _selectedImages,
          isFeatured: isFeatured,
        );
        _showToast(AppTexts.productCreated, isSuccess: true);
      } else {
        // Update existing product
        await ProductService.updateProduct(
          id: product.id,
          name: name,
          description: description,
          price: price,
          stockQuantity: stock,
          categoryId: categoryId,
          newImageFiles: _selectedImages.isNotEmpty ? _selectedImages : null,
          isFeatured: isFeatured,
        );
        _showToast(AppTexts.productUpdated, isSuccess: true);
      }

      Navigator.of(context).pop();
      _selectedImages.clear();
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
    } finally {
      _setLoading(false);
    }
  }

  // Toggle product status
  Future<void> toggleProductStatus(ProductModel product) async {
    try {
      await ProductService.toggleProductStatus(product.id, !product.isActive);
      _showToast(
        product.isActive ? 'Product deactivated' : 'Product activated',
        isSuccess: true,
      );
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
    }
  }

  // Show delete confirmation dialog
  Future<void> showDeleteConfirmation(BuildContext context, ProductModel product) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppTexts.deleteProduct),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppTexts.deleteConfirmation),
            const SizedBox(height: AppSizes.sm),
            Text(
              AppTexts.actionCannotBeUndone,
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
              await _deleteProduct(product);
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: Text(AppTexts.delete),
          ),
        ],
      ),
    );
  }

  // Delete product
  Future<void> _deleteProduct(ProductModel product) async {
    try {
      await ProductService.deleteProduct(product.id);
      _showToast(AppTexts.productDeleted, isSuccess: true);
    } catch (e) {
      _showToast(e.toString(), isSuccess: false);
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
