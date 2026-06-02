import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../data/models/shop_profile.dart';
import '../../../../providers/shop_provider.dart';

class SetupWizardPage extends StatefulWidget {
  const SetupWizardPage({super.key});

  @override
  State<SetupWizardPage> createState() => _SetupWizardPageState();
}

class _SetupWizardPageState extends State<SetupWizardPage> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _shopNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _addressController = TextEditingController();
  
  String _selectedBusinessType = 'Poultry Feed & Agro Product';
  String _selectedCurrency = '৳';
  String? _selectedLogoPath;

  final List<String> _businessTypes = [
    'Poultry Feed & Agro Product',
    'Veterinary Pharmacy & Medicine',
    'Supplement & Hatchery Supplies',
    'General Agro Farm Shop',
  ];

  final List<String> _currencies = ['৳', '$', '₹', '€', '£'];

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
      if (pickedFile != null) {
        setState(() {
          _selectedLogoPath = pickedFile.path;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking logo: $e')),
      );
    }
  }

  void _submitData() async {
    if (!_formKey.currentState!.validate()) return;

    final profile = ShopProfile(
      shopName: _shopNameController.text.trim(),
      ownerName: _ownerNameController.text.trim(),
      mobile: _mobileController.text.trim(),
      whatsapp: _whatsappController.text.trim().isNotEmpty ? _whatsappController.text.trim() : null,
      address: _addressController.text.trim(),
      businessType: _selectedBusinessType,
      currency: _selectedCurrency,
      logoPath: _selectedLogoPath,
    );

    final success = await Provider.of<ShopProvider>(context, listen: false).saveProfile(profile);

    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Shop setup completed successfully!')),
        );
        // Refresh app state
        Provider.of<ShopProvider>(context, listen: false).checkInitialization();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save shop settings. Try again.')),
        );
      }
    }
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _ownerNameController.dispose();
    _mobileController.dispose();
    _whatsappController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shopProv = context.watch<ShopProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '🌿',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Shop Setup Wizard',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Configure your shop to customize invoice headers, reports, currency and receipt printouts.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),

                  // Image picker container
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                          backgroundImage: _selectedLogoPath != null
                              ? FileImage(File(_selectedLogoPath!))
                              : null,
                          child: _selectedLogoPath == null
                              ? Icon(Icons.storefront, size: 48, color: theme.colorScheme.primary)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: theme.colorScheme.secondary,
                            child: IconButton(
                              icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                              onPressed: _pickImage,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Shop Name
                  TextFormField(
                    controller: _shopNameController,
                    decoration: const InputDecoration(
                      labelText: 'Shop Name *',
                      prefixIcon: Icon(Icons.store),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter shop name' : null,
                  ),
                  const SizedBox(height: 16),

                  // Owner Name
                  TextFormField(
                    controller: _ownerNameController,
                    decoration: const InputDecoration(
                      labelText: 'Owner Name *',
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter owner name' : null,
                  ),
                  const SizedBox(height: 16),

                  // Mobile
                  TextFormField(
                    controller: _mobileController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number *',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter mobile number' : null,
                  ),
                  const SizedBox(height: 16),

                  // WhatsApp
                  TextFormField(
                    controller: _whatsappController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'WhatsApp Number (Optional)',
                      prefixIcon: Icon(Icons.chat_bubble_outline),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Address
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Shop Address *',
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter shop address' : null,
                  ),
                  const SizedBox(height: 16),

                  // Business Type Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedBusinessType,
                    decoration: const InputDecoration(
                      labelText: 'Business Type',
                      prefixIcon: Icon(Icons.business_center),
                    ),
                    items: _businessTypes
                        .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedBusinessType = val);
                    },
                  ),
                  const SizedBox(height: 16),

                  // Currency Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedCurrency,
                    decoration: const InputDecoration(
                      labelText: 'Primary Currency',
                      prefixIcon: Icon(Icons.monetization_on),
                    ),
                    items: _currencies
                        .map((cur) => DropdownMenuItem(value: cur, child: Text(cur)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCurrency = val);
                    },
                  ),
                  const SizedBox(height: 32),

                  shopProv.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _submitData,
                          child: const Text('Complete Setup'),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
