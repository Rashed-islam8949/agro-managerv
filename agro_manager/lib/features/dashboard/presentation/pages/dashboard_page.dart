import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../providers/shop_provider.dart';
import '../../../../providers/product_provider.dart';
import '../../../../providers/people_provider.dart';
import '../../../../providers/security_provider.dart';

// Import Screens to navigate
import '../../products/presentation/pages/product_list_page.dart';
import '../../sales/presentation/pages/invoice_creation_page.dart';
import '../../reports/presentation/pages/reports_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Reload stats on startup
      Provider.of<ProductProvider>(context, listen: false).fetchProducts();
      Provider.of<PeopleProvider>(context, listen: false).fetchAll();
    });
  }

  void _navigateTo(Widget targetScreen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => targetScreen),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    backgroundColor: color.withOpacity(0.1),
                    child: Icon(icon, color: color),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Outfit',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickMenuButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.cardColor.withOpacity(0.6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withOpacity(0.1),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shopProv = context.watch<ShopProvider>();
    final prodProv = context.watch<ProductProvider>();
    final peopleProv = context.watch<PeopleProvider>();
    final secProv = context.watch<SecurityProvider>();
    final theme = Theme.of(context);

    final shop = shopProv.profile!;
    final cur = shop.currency;

    return Scaffold(
      appBar: AppBar(
        title: Text(shop.shopName),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            onPressed: () {
              secProv.lockApp();
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: theme.colorScheme.primary),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                backgroundImage: shop.logoPath != null ? FileImage(File(shop.logoPath!)) : null,
                child: shop.logoPath == null
                    ? Icon(Icons.store, size: 40, color: theme.colorScheme.primary)
                    : null,
              ),
              accountName: Text(
                shop.shopName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              accountEmail: Text('Owner: ${shop.ownerName}'),
            ),
            ListTile(
              leading: const Icon(Icons.storefront),
              title: const Text('Edit Shop Profile'),
              onTap: () {
                Navigator.pop(context);
                // Open dynamic profile editor settings
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Shop profile edit available in Settings.')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.security),
              title: const Text('Security Configuration'),
              onTap: () {
                Navigator.pop(context);
                // Security configuration
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.backup),
              title: const Text('Backups & Cloud restore'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Agro Manager v1.0.0',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await prodProv.fetchProducts();
            await peopleProv.fetchAll();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Shop Branding Dashboard Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [theme.colorScheme.primary, theme.colorScheme.primary.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white,
                        backgroundImage: shop.logoPath != null ? FileImage(File(shop.logoPath!)) : null,
                        child: shop.logoPath == null
                            ? Icon(Icons.local_pharmacy, size: 36, color: theme.colorScheme.primary)
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shop.shopName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              shop.businessType,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '📍 ${shop.address}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Metrics Grid Section
                Text(
                  'BUSINESS INSIGHTS',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.25,
                  children: [
                    _buildMetricCard(
                      title: 'Inventory Value',
                      value: '$cur ${prodProv.totalInventoryValue.toStringAsFixed(1)}',
                      icon: Icons.inventory_2,
                      color: Colors.teal,
                      onTap: () => _navigateTo(const ProductListPage()),
                    ),
                    _buildMetricCard(
                      title: 'Customer Dues',
                      value: '$cur ${peopleProv.totalCustomerDues.toStringAsFixed(1)}',
                      icon: Icons.payments,
                      color: Colors.red,
                    ),
                    _buildMetricCard(
                      title: 'Supplier Payable',
                      value: '$cur ${peopleProv.totalSupplierDues.toStringAsFixed(1)}',
                      icon: Icons.account_balance_wallet,
                      color: Colors.orange,
                    ),
                    _buildMetricCard(
                      title: 'Low Stock Items',
                      value: '${prodProv.lowStockProducts.length} Items',
                      icon: Icons.warning_amber_rounded,
                      color: prodProv.lowStockProducts.isNotEmpty ? Colors.red : Colors.green,
                      onTap: () => _navigateTo(const ProductListPage(showLowStockOnly: true)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Quick Menu Options Grid
                Text(
                  'QUICK ACTIONS',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 0.9,
                  children: [
                    _buildQuickMenuButton(
                      label: 'Cart / POS\nSale',
                      icon: Icons.point_of_sale,
                      color: Colors.green,
                      onTap: () => _navigateTo(const InvoiceCreationPage()),
                    ),
                    _buildQuickMenuButton(
                      label: 'Products\nCatalogue',
                      icon: Icons.shopping_basket,
                      color: Colors.blue,
                      onTap: () => _navigateTo(const ProductListPage()),
                    ),
                    _buildQuickMenuButton(
                      label: 'Purchase\nReplenish',
                      icon: Icons.add_business_outlined,
                      color: Colors.teal,
                      onTap: () {
                        // Navigate to purchase
                      },
                    ),
                    _buildQuickMenuButton(
                      label: 'Customers\nLedger',
                      icon: Icons.supervised_user_circle,
                      color: Colors.purple,
                      onTap: () {
                        // Navigate to Customers
                      },
                    ),
                    _buildQuickMenuButton(
                      label: 'Suppliers\nLedger',
                      icon: Icons.hail_rounded,
                      color: Colors.deepOrange,
                      onTap: () {
                        // Navigate to Suppliers
                      },
                    ),
                    _buildQuickMenuButton(
                      label: 'Analytics\nReports',
                      icon: Icons.bar_chart,
                      color: Colors.indigo,
                      onTap: () => _navigateTo(const ReportsPage()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
