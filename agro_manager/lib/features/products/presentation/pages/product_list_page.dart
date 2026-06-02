import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../data/models/product.dart';
import '../../../../providers/product_provider.dart';
import '../../../../providers/shop_provider.dart';
import 'product_entry_page.dart';

class ProductListPage extends StatefulWidget {
  final bool showLowStockOnly;
  const ProductListPage({super.key, this.showLowStockOnly = false});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  String _searchQuery = '';
  String _selectedFilter = 'All';
  late bool _filterLowStock;

  final List<String> _filterCategories = ['All', 'Feed', 'Medicine', 'Vaccine', 'Supplement', 'Others'];

  @override
  void initState() {
    super.initState();
    _filterLowStock = widget.showLowStockOnly;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).fetchProducts();
    });
  }

  void _confirmDelete(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text('Are you sure you want to delete ${product.name}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await Provider.of<ProductProvider>(context, listen: false)
                  .deleteProduct(product.id!);
              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Product deleted successfully.')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showMovementHistory(BuildContext context, Product product) async {
    final prodProv = Provider.of<ProductProvider>(context, listen: false);
    final movements = await prodProv.getStockMovements(product.id!);
    final shop = Provider.of<ShopProvider>(context, listen: false).profile!;

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stock Movement History',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              product.name,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const Divider(),
            Expanded(
              child: movements.isEmpty
                  ? const Center(child: Text('No stock movements recorded for this product.'))
                  : ListView.builder(
                      itemCount: movements.length,
                      itemBuilder: (context, index) {
                        final m = movements[index];
                        final dateStr = DateFormat('dd MMM yyyy, hh:mm a')
                            .format(DateTime.tryParse(m.date) ?? DateTime.now());
                        
                        IconData icon;
                        Color color;

                        switch (m.type) {
                          case 'IN_PURCHASE':
                            icon = Icons.add_circle;
                            color = Colors.green;
                            break;
                          case 'OUT_SALE':
                            icon = Icons.remove_circle;
                            color = Colors.red;
                            break;
                          case 'ADJUSTMENT_IN':
                            icon = Icons.tune;
                            color = Colors.teal;
                            break;
                          default:
                            icon = Icons.tune;
                            color = Colors.orange;
                        }

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color.withOpacity(0.1),
                            child: Icon(icon, color: color, size: 20),
                          ),
                          title: Text(
                            '${m.type.replaceAll('_', ' ')}: ${m.quantity} ${product.unit}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          subtitle: Text(
                            '${m.description ?? ""}\n$dateStr',
                            style: const TextStyle(fontSize: 11),
                          ),
                          isThreeLine: true,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prodProv = context.watch<ProductProvider>();
    final shop = context.watch<ShopProvider>().profile!;
    final theme = Theme.of(context);

    // Filter Logic
    List<Product> list = _filterLowStock ? prodProv.lowStockProducts : prodProv.products;

    if (_selectedFilter != 'All') {
      list = list.where((p) => p.category == _selectedFilter).toList();
    }

    if (_searchQuery.isNotEmpty) {
      list = list.where((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase()) || 
                              (p.brand != null && p.brand!.toLowerCase().contains(_searchQuery.toLowerCase())))
                 .toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_filterLowStock ? 'Low Stock Alerts' : 'Products Catalog'),
        actions: [
          IconButton(
            icon: Icon(_filterLowStock ? Icons.warning : Icons.warning_amber),
            color: _filterLowStock ? Colors.orange : Colors.grey,
            onPressed: () {
              setState(() {
                _filterLowStock = !_filterLowStock;
              });
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ProductEntryPage()),
          );
        },
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search product or brand name...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),

          // Horizontal Category Chips filter
          Container(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _filterCategories.length,
              itemBuilder: (context, index) {
                final category = _filterCategories[index];
                final isSelected = _selectedFilter == category;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary.withOpacity(0.2),
                    checkmarkColor: theme.colorScheme.primary,
                    onSelected: (val) {
                      setState(() => _selectedFilter = category);
                    },
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // Product List
          Expanded(
            child: prodProv.isLoading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inventory, size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text(
                              'No products found.',
                              style: TextStyle(color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final p = list[index];

                          // Alert badge text/color calculations
                          String? badgeText;
                          Color badgeColor = Colors.transparent;

                          if (p.isExpired) {
                            badgeText = 'EXPIRED';
                            badgeColor = Colors.red;
                          } else if (p.isNearExpiry) {
                            badgeText = 'EXPIRING SOON';
                            badgeColor = Colors.amber;
                          } else if (p.isLowStock) {
                            badgeText = 'LOW STOCK';
                            badgeColor = Colors.redAccent;
                          }

                          return Card(
                            elevation: 1,
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Category Avatar Icon
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: theme.colorScheme.primary.withOpacity(0.08),
                                    child: Text(
                                      p.category == 'Feed'
                                          ? '🌾'
                                          : p.category == 'Medicine'
                                              ? '💊'
                                              : p.category == 'Vaccine'
                                                  ? '💉'
                                                  : '🌿',
                                      style: const TextStyle(fontSize: 22),
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  // Core Text details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                p.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                            if (badgeText != null)
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: badgeColor.withOpacity(0.15),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  badgeText,
                                                  style: TextStyle(
                                                    color: badgeColor,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        if (p.brand != null)
                                          Text(
                                            p.brand!,
                                            style: TextStyle(
                                                color: Colors.grey.shade600, fontSize: 12),
                                          ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Cost: ${shop.currency} ${p.buyPrice} | Sale: ${shop.currency} ${p.salePrice}',
                                              style: TextStyle(
                                                  color: Colors.grey.shade700, fontSize: 12),
                                            ),
                                            Text(
                                              'Stock: ${p.stock} ${p.unit}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: p.isLowStock ? Colors.red : Colors.grey.shade800,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (p.expiryDate != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'Expiry: ${DateFormat('dd MMM yyyy').format(DateTime.parse(p.expiryDate!))}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: p.isExpired
                                                  ? Colors.red
                                                  : p.isNearExpiry
                                                      ? Colors.amber.shade800
                                                      : Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),

                                  // Popup Action triggers
                                  PopupMenuButton<String>(
                                    onSelected: (action) {
                                      if (action == 'edit') {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (context) => ProductEntryPage(product: p)),
                                        );
                                      } else if (action == 'history') {
                                        _showMovementHistory(context, p);
                                      } else if (action == 'delete') {
                                        _confirmDelete(context, p);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                          value: 'edit',
                                          child: ListTile(
                                              leading: Icon(Icons.edit, size: 20),
                                              title: Text('Edit Info', style: TextStyle(fontSize: 13)))),
                                      const PopupMenuItem(
                                          value: 'history',
                                          child: ListTile(
                                              leading: Icon(Icons.history, size: 20),
                                              title: Text('Movements', style: TextStyle(fontSize: 13)))),
                                      const PopupMenuItem(
                                          value: 'delete',
                                          child: ListTile(
                                              leading: Icon(Icons.delete, color: Colors.red, size: 20),
                                              title: Text('Delete',
                                                  style: TextStyle(color: Colors.red, fontSize: 13)))),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
