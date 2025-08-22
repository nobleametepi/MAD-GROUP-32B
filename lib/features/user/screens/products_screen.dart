import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/user_home_controller.dart';
import '../../../data/models/product.dart';
import '../widgets/user_bottom_navigation.dart';
import 'product_details_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<ProductModel> allProducts = [];
  List<ProductModel> filteredProducts = [];
  String selectedCategory = 'All';
  String selectedSortOption = 'name_asc';
  double minPrice = 0;
  double maxPrice = 1000;
  double currentMinPrice = 0;
  double currentMaxPrice = 1000;
  bool isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  final Map<String, String> sortOptions = {
    'name_asc': 'Name (A-Z)',
    'name_desc': 'Name (Z-A)',
    'price_asc': 'Price (Low to High)',
    'price_desc': 'Price (High to Low)',
    'newest': 'Newest First',
    'oldest': 'Oldest First',
  };

  @override
  void initState() {
    super.initState();
    // Use Future.microtask instead of addPostFrameCallback to avoid setState during build errors
    Future.microtask(() {
      if (mounted) {
        _loadProducts();
      }
    });
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final homeController = Provider.of<UserHomeController>(context, listen: false);
      // Load data if not already loaded
      if (homeController.categories.isEmpty) {
        await homeController.loadHomeData();
      }

      // Get all products from all categories
      List<ProductModel> products = [];
      for (final category in homeController.categories) {
        final categoryProducts = await homeController.getProductsByCategory(category.id);
        products.addAll(categoryProducts);
      }

      // Calculate price range
      if (products.isNotEmpty) {
        minPrice = products.map((p) => p.price).reduce((a, b) => a < b ? a : b);
        maxPrice = products.map((p) => p.price).reduce((a, b) => a > b ? a : b);
        currentMinPrice = minPrice;
        currentMaxPrice = maxPrice;
      }

      if (mounted) {
        setState(() {
          allProducts = products;
          filteredProducts = products;
          isLoading = false;
        });
      }

      _applyFiltersAndSort();
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading products: $e')),
        );
      }
    }
  }

  void _applyFiltersAndSort() {
    setState(() {
      // Start with all products
      List<ProductModel> filtered = List.from(allProducts);

      // Apply search filter
      if (_searchController.text.isNotEmpty) {
        final query = _searchController.text.toLowerCase();
        filtered = filtered.where((product) =>
            product.name.toLowerCase().contains(query) ||
            product.description.toLowerCase().contains(query)
        ).toList();
      }

      // Apply category filter
      if (selectedCategory != 'All') {
        filtered = filtered.where((p) => p.categoryId == selectedCategory).toList();
      }


      // Apply price filter
      filtered = filtered.where((p) =>
          p.price >= currentMinPrice && p.price <= currentMaxPrice
      ).toList();

      // Apply sorting
      switch (selectedSortOption) {
        case 'name_asc':
          filtered.sort((a, b) => a.name.compareTo(b.name));
          break;
        case 'name_desc':
          filtered.sort((a, b) => b.name.compareTo(a.name));
          break;
        case 'price_asc':
          filtered.sort((a, b) => a.price.compareTo(b.price));
          break;
        case 'price_desc':
          filtered.sort((a, b) => b.price.compareTo(a.price));
          break;
        case 'newest':
          filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          break;
        case 'oldest':
          filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          break;
      }

      filteredProducts = filtered;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: _showSortDialog,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _applyFiltersAndSort();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (value) => _applyFiltersAndSort(),
            ),
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filter summary and category chips
                _buildFilterSummary(),

                // Products Grid
                Expanded(
                  child: filteredProducts.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off, size: 64, color: Colors.grey),
                              SizedBox(height: 16),
                              Text(
                                'No products found',
                                style: TextStyle(fontSize: 18, color: Colors.grey),
                              ),
                              Text(
                                'Try adjusting your filters',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadProducts,
                          child: GridView.builder(
                            padding: const EdgeInsets.all(16),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.75,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: filteredProducts.length,
                            itemBuilder: (context, index) {
                              final product = filteredProducts[index];
                              return _buildProductCard(product);
                            },
                          ),
                        ),
                ),
              ],
            ),
      bottomNavigationBar: const UserBottomNavigation(currentIndex: 1),
    );
  }

  Widget _buildFilterSummary() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          // Results count and active filters
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${filteredProducts.length} products found',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),

              if (selectedCategory != 'All' ||
                  currentMinPrice != minPrice ||
                  currentMaxPrice != maxPrice ||
                  _searchController.text.isNotEmpty)
                TextButton(
                  onPressed: _clearAllFilters,
                  child: const Text('Clear Filters'),
                ),
            ],
          ),
          SizedBox(height: 12),

          // Category filter chips
          SizedBox(
            height: 40,
            child: Consumer<UserHomeController>(
              builder: (context, controller, child) {
                final categories = ['All', ...controller.categories.map((c) => c.id)];
                final categoryNames = ['All', ...controller.categories.map((c) => c.name)];

                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final categoryId = categories[index];
                    final categoryName = categoryNames[index];
                    final isSelected = selectedCategory == categoryId;

                    return Container(
                      margin: EdgeInsets.only(
                        left: index == 0 ? 0 : 8,
                        right: index == categories.length - 1 ? 0 : 8,
                      ),
                      child: FilterChip(
                        label: Text(categoryName),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              selectedCategory = categoryId;
                            });
                            _applyFiltersAndSort();
                          }
                        },
                        selectedColor: Colors.blue.withValues(alpha: 0.2),
                        checkmarkColor: Colors.blue,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailsScreen(
              productId: product.id,
            ),
          ),
        );
      },
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  image: product.imageUrls.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(product.imageUrls.first),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: product.imageUrls.isEmpty ? Colors.grey[300] : null,
                ),
                child: Stack(
                  children: [
                    if (product.imageUrls.isEmpty)
                      const Center(
                        child: Icon(
                          Icons.image,
                          size: 50,
                          color: Colors.grey,
                        ),
                      ),
                    if (product.stockQuantity == 0)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            'OUT OF STOCK',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'GHS ${product.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (product.stockQuantity > 0)
                    Text(
                      '${product.stockQuantity} in stock',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(20),
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filter Products',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _applyFiltersAndSort();
                    },
                    child: const Text('Apply'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Price Range Filter
              const Text('Price Range', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              RangeSlider(
                values: RangeValues(currentMinPrice, currentMaxPrice),
                min: minPrice,
                max: maxPrice,
                divisions: 20,
                labels: RangeLabels(
                  'GHS ${currentMinPrice.toStringAsFixed(0)}',
                  'GHS ${currentMaxPrice.toStringAsFixed(0)}',
                ),
                onChanged: (RangeValues values) {
                  setModalState(() {
                    currentMinPrice = values.start;
                    currentMaxPrice = values.end;
                  });
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('GHS ${currentMinPrice.toStringAsFixed(0)}'),
                  Text('GHS ${currentMaxPrice.toStringAsFixed(0)}'),
                ],
              ),

              const SizedBox(height: 20),

              // Stock Status Filter
              const Text('Stock Status', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              // You can add stock status filtering here if needed

              const Spacer(),

              // Reset Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    setModalState(() {
                      currentMinPrice = minPrice;
                      currentMaxPrice = maxPrice;
                      selectedCategory = 'All';
                    });
                  },
                  child: const Text('Reset Filters'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSortDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sort Products',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ...sortOptions.entries.map((entry) {
              return RadioListTile<String>(
                title: Text(entry.value),
                value: entry.key,
                groupValue: selectedSortOption,
                onChanged: (value) {
                  setState(() {
                    selectedSortOption = value!;
                  });
                  Navigator.pop(context);
                  _applyFiltersAndSort();
                },
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  void _clearAllFilters() {
    setState(() {
      selectedCategory = 'All';
      currentMinPrice = minPrice;
      currentMaxPrice = maxPrice;
      selectedSortOption = 'name_asc';
      _searchController.clear();
    });
    _applyFiltersAndSort();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
