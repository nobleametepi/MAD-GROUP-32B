import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../common/widgets/custom_bottom_navigation.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/texts.dart';
import '../../../utils/constants/sizes.dart';
import '../../../routes/app_routes.dart';
import '../../../data/services/auth_service.dart';
import '../controllers/admin_dashboard_controller.dart';
import 'package:provider/provider.dart';
import '../screens/product_management_screen.dart';
import '../screens/order_management_screen.dart';
import '../screens/user_management_screen.dart';
import '../screens/admin_profile_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  final String? initialRoute;
  const AdminHomeScreen({super.key, this.initialRoute});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const _AdminDashboard(),
    const ProductManagementScreen(),
    const OrderManagementScreen(),
    const UserManagementScreen(),
    const AdminProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _setInitialIndex();
  }

  void _setInitialIndex() {
    if (widget.initialRoute != null) {
      switch (widget.initialRoute) {
        case AppRoutes.adminHome:
          _currentIndex = 0;
          break;
        case AppRoutes.adminProducts:
        case AppRoutes.addProduct:
          _currentIndex = 1;
          break;
        case AppRoutes.adminOrders:
          _currentIndex = 2;
          break;
        case AppRoutes.adminUsers:
          _currentIndex = 3;
          break;
        case AppRoutes.adminProfile:
          _currentIndex = 4;
          break;
        case AppRoutes.adminCategories:
        case AppRoutes.addCategory:
          // For categories, show them in the product management screen
          _currentIndex = 1;
          break;
        case AppRoutes.adminAnalytics:
          // For analytics, show them in the dashboard
          _currentIndex = 0;
          break;
        default:
          _currentIndex = 0;
      }
    }
  }

  void _onBottomNavTap(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _screens[_currentIndex],
      bottomNavigationBar: CustomBottomNavigation(
        currentIndex: _currentIndex,
        onTap: _onBottomNavTap,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _AdminDashboard extends StatelessWidget {
  const _AdminDashboard();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminDashboardController()..loadDashboardData(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textWhite,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await AuthService.signOut();
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              },
            ),
          ],
        ),
        body: Consumer<AdminDashboardController>(
          builder: (context, controller, child) {
            if (controller.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return RefreshIndicator(
              onRefresh: controller.loadDashboardData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.defaultSpace),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Section
                    _buildWelcomeSection(context),

                    const SizedBox(height: AppSizes.spaceBtwSections),

                    // Key Metrics Cards
                    _buildMetricsCards(controller),

                    const SizedBox(height: AppSizes.spaceBtwSections),

                    // Revenue Analytics
                    _buildRevenueSection(controller),

                    const SizedBox(height: AppSizes.spaceBtwSections),

                    // Quick Actions
                    _buildQuickActions(context),

                    const SizedBox(height: AppSizes.spaceBtwSections),

                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWelcomeSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome Back, Admin!',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.textWhite,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            'Here\'s what\'s happening with your store today',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textWhite.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCards(AdminDashboardController controller) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: AppTexts.totalRevenue,
                value: '${AppTexts.currency}${controller.formatCurrency(controller.totalRevenue)}',
                icon: Icons.attach_money,
                color: AppColors.success,
                growth: controller.revenueGrowth,
              ),
            ),
            const SizedBox(width: AppSizes.spaceBtwItems),
            Expanded(
              child: _MetricCard(
                title: AppTexts.totalOrders,
                value: '${controller.totalOrders}',
                icon: Icons.receipt_long,
                color: AppColors.primary,
                growth: controller.orderGrowth,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.spaceBtwItems),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: AppTexts.totalProducts,
                value: '${controller.totalProducts}',
                icon: Icons.inventory,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: AppSizes.spaceBtwItems),
            Expanded(
              child: _MetricCard(
                title: AppTexts.totalUsers,
                value: '${controller.totalUsers}',
                icon: Icons.people,
                color: AppColors.info,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRevenueSection(AdminDashboardController controller) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Revenue Overview',
                style: TextStyle(
                  fontSize: AppSizes.fontSizeXl,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                AppTexts.thisMonth,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: AppSizes.fontSizeMd,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceBtwItems),
          Text(
            '${AppTexts.currency}${controller.formatCurrency(controller.currentMonthRevenue)}',
            style: TextStyle(
              fontSize: AppSizes.fontSizeXxl,
              fontWeight: FontWeight.bold,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: AppSizes.sm),
          Row(
            children: [
              Icon(
                controller.revenueGrowth >= 0 ? Icons.trending_up : Icons.trending_down,
                color: controller.revenueGrowth >= 0 ? AppColors.success : AppColors.error,
                size: AppSizes.iconSm,
              ),
              const SizedBox(width: AppSizes.xs),
              Text(
                '${controller.revenueGrowth.toStringAsFixed(1)}% from last month',
                style: TextStyle(
                  color: controller.revenueGrowth >= 0 ? AppColors.success : AppColors.error,
                  fontSize: AppSizes.fontSizeSm,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: AppSizes.fontSizeXl,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSizes.spaceBtwItems),
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                title: 'Add Product',
                icon: Icons.add_box,
                color: AppColors.primary,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.addProduct);
                },
              ),
            ),
            const SizedBox(width: AppSizes.spaceBtwItems),
            Expanded(
              child: _QuickActionCard(
                title: 'Add Category',
                icon: Icons.category,
                color: AppColors.secondary,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.addCategory);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.spaceBtwItems),
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                title: 'View Orders',
                icon: Icons.list_alt,
                color: AppColors.success,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.adminOrders);
                },
              ),
            ),
            const SizedBox(width: AppSizes.spaceBtwItems),
            Expanded(
              child: _QuickActionCard(
                title: 'Manage Users',
                icon: Icons.people,
                color: AppColors.info,
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.adminUsers);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final double? growth;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.growth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: AppSizes.iconMd),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
            softWrap: true,
          ),
          if (growth != null) ...[
            const SizedBox(height: AppSizes.sm),
            Row(
              children: [
                Icon(
                  growth! >= 0 ? Icons.trending_up : Icons.trending_down,
                  color: growth! >= 0 ? AppColors.success : AppColors.error,
                  size: AppSizes.iconSm,
                ),
                const SizedBox(width: AppSizes.xs),
                Expanded(
                  child: Text(
                    '${growth!.toStringAsFixed(1)}% from last period',
                    style: TextStyle(
                      color: growth! >= 0 ? AppColors.success : AppColors.error,
                      fontSize: AppSizes.fontSizeSm,
                      fontWeight: FontWeight.w500,
                    ),
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSizes.md),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppSizes.cardRadiusSm),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: AppSizes.iconLg,
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
