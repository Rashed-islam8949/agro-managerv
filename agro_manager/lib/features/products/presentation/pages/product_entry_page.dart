import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../data/models/product.dart';
import '../../../../providers/product_provider.dart';
import '../../../../providers/people_provider.dart';

class ProductEntryPage extends StatefulWidget {
  final Product? product; // Null for Add Product, non-null for Edit Product
  const ProductEntryPage({super.key, this.product});

  @override
  State<ProductEntryPage> createState() => _ProductEntryPageState();
}

class _ProductEntryPageState extends State<ProductEntryPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _buyPriceController = TextEditingController();
  final _salePriceController = TextEditingController();
  final _stockController = TextEditingController();
  final _unitController = TextEditingController();
  final _lowStockController = TextEditingController();
  
  String _selectedCategory = 'Feed';
  DateTime? _selectedExpiryDate;
  int? _selectedSupplierId;

  final List<String> _categories = ['Feed', 'Medicine', 'Vaccine', 'Supplement', 'Others'];

  @override
  void initState() {
    super.initState();
    
    // Load existing values if editing
    if (widget.product != null) {
      final p = widget.product!;
      _nameController.text = p.name;
      _brandController.text = p.brand ?? '';
      _buyPriceController.text = p.buyPrice.toString();
      _salePriceController.text = p.salePrice.toString();
      _stockController.text = p.stock.toString();
      _unitController.text = p.unit;
      _lowStockController.text = p.lowStockLimit.toString();
      _selectedCategory = p.category;
      _selectedSupplierId = p.supplierId;
      if (p.expiryDate != null) {
        _selectedExpiryDate = DateTime.tryParse(p.expiryDate!);
      }
    } else {
      _stockController.text = '0.0';
      _lowStockController.text = '5.0';
      _unitController.text = 'kg';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PeopleProvider>(context, listen: false).fetchSuppliers();
    });
  }

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedExpiryDate ?? DateTime.now().add(const Duration(days: 90)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );

    if (picked != null) {
      setState(() {
        _selectedExpiryDate = picked;
      });
    }
  }

  void _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final brand = _brandController.text.trim().isNotEmpty ? _brandController.text.trim() : null;
    final buyPrice = double.parse(_buyPriceController.text.trim());
    final salePrice = double.parse(_salePriceController.text.trim());
    final stock = double.parse(_stockController.text.trim());
    final unit = _unitController.text.trim();
    final lowStock = double.parse(_lowStockController.text.trim());

    final product = Product(
      id: widget.product?.id,
      name: name,
      category: _selectedCategory,
      brand: brand,
      buyPrice: buyPrice,
      salePrice: salePrice,
      stock: stock,
      unit: unit,
      lowStockLimit: lowStock,
      expiryDate: _selectedExpiryDate?.toIso8601String(),
      supplierId: _selectedSupplierId,
    );

    final prodProv = Provider.of<ProductProvider>(context, listen: false);
    bool success;

    if (widget.product == null) {
      success = await prodProv.addProduct(product);
    } else {
      success = await prodProv.updateProduct(product);
    }

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product ${widget.product == null ? "added" : "updated"} successfully!')),
      );
      Navigator.pop(context);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save product. Check inputs.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _buyPriceController.dispose();
    _salePriceController.dispose();
    _stockController.dispose();
    _unitController.dispose();
    _lowStockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suppliers = context.watch<PeopleProvider>().suppliers;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? 'Add New Product' : 'Edit Product'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Product Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name *',
                    prefixIcon: Icon(Icons.shopping_bag),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter product name' : null,
                ),
                const SizedBox(height: 16),

                // Category Dropdown
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Product Category *',
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: _categories
                      .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCategory = val);
                  },
                ),
                const SizedBox(height: 16),

                // Brand
                TextFormField(
                  controller: _brandController,
                  decoration: const InputDecoration(
                    labelText: 'Brand / Manufacturer',
                    prefixIcon: Icon(Icons.branding_watermark),
                  ),
                ),
                const SizedBox(height: 16),

                // Prices: Buy & Sale Row
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _buyPriceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Buy Cost *',
                          prefixIcon: Icon(Icons.download),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (double.tryParse(v) == null) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _salePriceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Sale Price *',
                          prefixIcon: Icon(Icons.upload),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (double.tryParse(v) == null) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Stock & Unit Row
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Current Stock *',
                          prefixIcon: Icon(Icons.warehouse),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (double.tryParse(v) == null) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(
                          labelText: 'Unit (e.g. kg, bag) *',
                          prefixIcon: Icon(Icons.scale),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Expiry Picker Card
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.date_range, color: Colors.grey),
                    title: const Text('Expiry Date (Optional)'),
                    subtitle: Text(
                      _selectedExpiryDate != null
                          ? DateFormat('dd MMMM yyyy').format(_selectedExpiryDate!)
                          : 'No expiry date configured',
                    ),
                    trailing: TextButton(
                      onPressed: _pickExpiryDate,
                      child: const Text('Select'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Low stock limit
                TextFormField(
                  controller: _lowStockController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Low Stock Alert Threshold *',
                    prefixIcon: Icon(Icons.notifications_active_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (double.tryParse(v) == null) return 'Invalid';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Supplier Dropdown list
                DropdownButtonFormField<int>(
                  value: _selectedSupplierId,
                  decoration: const InputDecoration(
                    labelText: 'Default Supplier (Optional)',
                    prefixIcon: Icon(Icons.person_pin),
                  ),
                  items: [
                    const DropdownMenuItem<int>(value: null, child: Text('No Default Supplier')),
                    ...suppliers.map((sup) => DropdownMenuItem<int>(
                          value: sup.id,
                          child: Text(sup.name),
                        )),
                  ],
                  onChanged: (val) {
                    setState(() => _selectedSupplierId = val);
                  },
                ),
                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _saveProduct,
                  child: Text(widget.product == null ? 'Add Product' : 'Update Details'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
