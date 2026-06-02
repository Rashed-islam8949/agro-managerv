import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/models/product.dart';
import '../../../../data/models/customer.dart';
import '../../../../providers/sales_provider.dart';
import '../../../../providers/product_provider.dart';
import '../../../../providers/people_provider.dart';
import '../../../../providers/shop_provider.dart';
import '../../../../core/utils/pdf_generator.dart';

class InvoiceCreationPage extends StatefulWidget {
  const InvoiceCreationPage({super.key});

  @override
  State<InvoiceCreationPage> createState() => _InvoiceCreationPageState();
}

class _InvoiceCreationPageState extends State<InvoiceCreationPage> {
  final _searchController = TextEditingController();
  final _discountController = TextEditingController(text: '0.0');
  final _paidController = TextEditingController(text: '0.0');
  
  int? _selectedCustomerId;
  String _productSearchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).fetchProducts();
      Provider.of<PeopleProvider>(context, listen: false).fetchCustomers();
      Provider.of<SalesProvider>(context, listen: false).clearCart();
    });
  }

  void _showAddCustomerDialog() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addrCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Customer'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name *'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number *'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: addrCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final cust = Customer(
                name: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                address: addrCtrl.text.trim().isNotEmpty ? addrCtrl.text.trim() : null,
              );
              final success = await Provider.of<PeopleProvider>(context, listen: false).addCustomer(cust);
              if (success && mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Customer registered successfully.')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _completeSale() async {
    final salesProv = Provider.of<SalesProvider>(context, listen: false);
    final shop = Provider.of<ShopProvider>(context, listen: false).profile!;
    final peopleProv = Provider.of<PeopleProvider>(context, listen: false);

    if (salesProv.cart.isEmpty) return;

    final subtotal = salesProv.cartSubtotal;
    final discount = double.tryParse(_discountController.text.trim()) ?? 0.0;
    final paid = double.tryParse(_paidController.text.trim()) ?? 0.0;
    
    final grandTotal = subtotal - discount;
    final due = grandTotal - paid;

    if (due > 0 && _selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Walk-in customers cannot have due balances. Select/create a Customer profile.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final saleId = await salesProv.checkout(
      customerId: _selectedCustomerId,
      discount: discount,
      paidAmount: paid,
      dueAmount: due > 0 ? due : 0.0,
    );

    if (saleId != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sale transaction recorded! Compiling PDF Invoice...')),
        );

        // Fetch just recorded items for print
        final saleItemsList = await salesProv.getSaleItems(saleId);
        final saleRecords = await salesProv.getSalesHistory();
        final newlySavedSaleMap = saleRecords.firstWhere((s) => s['id'] == saleId);
        final saleModel = Sale.fromMap(newlySavedSaleMap);

        Map<String, dynamic>? linkedCustMap;
        if (_selectedCustomerId != null) {
          linkedCustMap = peopleProv.customers
              .firstWhere((c) => c.id == _selectedCustomerId)
              .toMap();
        }

        // Trigger PDF printer helper directly
        await PdfGenerator.generateAndPrintInvoice(
          shop: shop,
          sale: saleModel,
          customer: linkedCustMap,
          items: saleItemsList,
        );

        setState(() {
          _selectedCustomerId = null;
          _discountController.text = '0.0';
          _paidController.text = '0.0';
        });

        // Refresh catalogues
        Provider.of<ProductProvider>(context, listen: false).fetchProducts();
        peopleProv.fetchAll();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checkout failed. Check stock availability.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shop = context.watch<ShopProvider>().profile!;
    final prodProv = context.watch<ProductProvider>();
    final peopleProv = context.watch<PeopleProvider>();
    final salesProv = context.watch<SalesProvider>();

    final cur = shop.currency;

    // Filter available catalog products
    final catalogList = prodProv.products.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_productSearchQuery.toLowerCase()) ||
          (p.brand != null && p.brand!.toLowerCase().contains(_productSearchQuery.toLowerCase()));
      return matchesSearch && p.stock > 0;
    }).toList();

    // Summary calculations
    final subtotal = salesProv.cartSubtotal;
    final discount = double.tryParse(_discountController.text) ?? 0.0;
    final grandTotal = subtotal - discount;
    final paid = double.tryParse(_paidController.text) ?? 0.0;
    final due = grandTotal - paid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing Checkout (POS)'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Customer Selection Panel
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _selectedCustomerId,
                      decoration: const InputDecoration(
                        labelText: 'Select Customer',
                        prefixIcon: Icon(Icons.person),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: [
                        const DropdownMenuItem<int>(value: null, child: Text('Walk-in Customer (Cash Only)')),
                        ...peopleProv.customers.map((c) => DropdownMenuItem<int>(
                              value: c.id,
                              child: Text('${c.name} (${c.phone})'),
                            )),
                      ],
                      onChanged: (val) {
                        setState(() => _selectedCustomerId = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _showAddCustomerDialog,
                    icon: const Icon(Icons.person_add),
                  ),
                ],
              ),
            ),

            // 2. Main POS Workspace splitting Cart items and Catalogue searching
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left Side: Active Cart Items list
                  Expanded(
                    flex: 6,
                    child: Card(
                      margin: const EdgeInsets.only(left: 12, bottom: 12, top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withOpacity(0.08),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Cart Basket', style: TextStyle(fontWeight: FontWeight.bold)),
                                Text('Total Items: ${salesProv.cart.length}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          Expanded(
                            child: salesProv.cart.isEmpty
                                ? const Center(child: Text('Add products from the catalog.'))
                                : ListView.builder(
                                    itemCount: salesProv.cart.length,
                                    itemBuilder: (context, index) {
                                      final cartEntry = salesProv.cart.values.elementAt(index);
                                      final Product product = cartEntry['product'];
                                      final double qty = cartEntry['quantity'];
                                      final double customPrice = cartEntry['customPrice'];

                                      return ListTile(
                                        title: Text(product.name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        subtitle: Text(
                                          'Unit: ${product.unit} | Stock: ${product.stock}',
                                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                                        ),
                                        trailing: SizedBox(
                                          width: 170,
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              // Price edit
                                              SizedBox(
                                                width: 55,
                                                child: TextFormField(
                                                  initialValue: customPrice.toString(),
                                                  keyboardType: TextInputType.number,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(fontSize: 12),
                                                  decoration: const InputDecoration(
                                                      contentPadding: EdgeInsets.zero, filled: false),
                                                  onChanged: (v) {
                                                    final pr = double.tryParse(v);
                                                    if (pr != null) {
                                                      salesProv.updateCartPrice(product.id!, pr);
                                                    }
                                                  },
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              // Quantity edit
                                              SizedBox(
                                                width: 40,
                                                child: TextFormField(
                                                  initialValue: qty.toString(),
                                                  keyboardType: TextInputType.number,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(fontSize: 12),
                                                  decoration: const InputDecoration(
                                                      contentPadding: EdgeInsets.zero, filled: false),
                                                  onChanged: (v) {
                                                    final q = double.tryParse(v);
                                                    if (q != null) {
                                                      salesProv.updateCartQuantity(product.id!, q);
                                                    }
                                                  },
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                                                onPressed: () => salesProv.removeFromCart(product.id!),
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
                    ),
                  ),

                  // Right Side: Quick Search product catalog list
                  Expanded(
                    flex: 4,
                    child: Card(
                      margin: const EdgeInsets.only(left: 8, right: 12, bottom: 12, top: 4),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: TextField(
                              style: const TextStyle(fontSize: 12),
                              decoration: const InputDecoration(
                                hintText: 'Search stock...',
                                prefixIcon: Icon(Icons.search, size: 16),
                                contentPadding: EdgeInsets.symmetric(vertical: 8),
                              ),
                              onChanged: (v) => setState(() => _productSearchQuery = v),
                            ),
                          ),
                          Expanded(
                            child: catalogList.isEmpty
                                ? const Center(child: Text('No stock', style: TextStyle(fontSize: 11)))
                                : ListView.builder(
                                    itemCount: catalogList.length,
                                    itemBuilder: (context, index) {
                                      final p = catalogList[index];
                                      return ListTile(
                                        title: Text(p.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                                        subtitle: Text(
                                          'Stock: ${p.stock} ${p.unit}\n$cur ${p.salePrice}',
                                          style: const TextStyle(fontSize: 9),
                                        ),
                                        onTap: () {
                                          salesProv.addToCart(p, 1.0);
                                        },
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 3. Billing Summary & Payment Panel
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: theme.cardColor,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -2))
                ],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Subtotal: $cur ${subtotal.toStringAsFixed(1)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      // Discount input
                      Expanded(
                        child: TextFormField(
                          controller: _discountController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Discount',
                            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          ),
                          onChanged: (v) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Paid input
                      Expanded(
                        child: TextFormField(
                          controller: _paidController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Paid Amount',
                            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          ),
                          onChanged: (v) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Payable: $cur ${grandTotal.toStringAsFixed(1)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Text(
                        'Due: $cur ${due > 0 ? due.toStringAsFixed(1) : "0.0"}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: due > 0 ? Colors.red : Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  salesProv.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: salesProv.cart.isEmpty ? null : _completeSale,
                          child: const Text('Complete POS Checkout & Print'),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
