import 'package:flutter/material.dart';
import '../core/database/db_helper.dart';
import '../data/models/customer.dart';
import '../data/models/supplier.dart';
import '../data/models/customer_transaction.dart';
import '../data/models/supplier_transaction.dart';

class PeopleProvider extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper();
  List<Customer> _customers = [];
  List<Supplier> _suppliers = [];
  bool _isLoading = false;

  List<Customer> get customers => _customers;
  List<Supplier> get suppliers => _suppliers;
  bool get isLoading => _isLoading;

  double get totalCustomerDues {
    return _customers.fold(0.0, (sum, c) => sum + c.dueBalance);
  }

  double get totalSupplierDues {
    return _suppliers.fold(0.0, (sum, s) => sum + s.dueBalance);
  }

  Future<void> fetchAll() async {
    _isLoading = true;
    notifyListeners();
    await fetchCustomers();
    await fetchSuppliers();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchCustomers() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('customers', orderBy: 'name ASC');
    _customers = maps.map((map) => Customer.fromMap(map)).toList();
    notifyListeners();
  }

  Future<void> fetchSuppliers() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('suppliers', orderBy: 'name ASC');
    _suppliers = maps.map((map) => Supplier.fromMap(map)).toList();
    notifyListeners();
  }

  // --- Customer Operations ---
  Future<bool> addCustomer(Customer customer) async {
    final db = await _dbHelper.database;
    try {
      await db.insert('customers', customer.toMap());
      await fetchCustomers();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateCustomer(Customer customer) async {
    final db = await _dbHelper.database;
    try {
      await db.update(
        'customers',
        customer.toMap(),
        where: 'id = ?',
        whereArgs: [customer.id],
      );
      await fetchCustomers();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> recordCustomerPayment(int customerId, double amount, String description) async {
    final db = await _dbHelper.database;
    try {
      await db.transaction((txn) async {
        // Fetch current customer to get balance
        final List<Map<String, dynamic>> maps = await txn.query(
          'customers',
          where: 'id = ?',
          whereArgs: [customerId],
        );
        if (maps.isEmpty) throw Exception('Customer not found');
        
        final customer = Customer.fromMap(maps.first);
        final newDue = customer.dueBalance - amount;

        // Update balance
        await txn.update(
          'customers',
          {'due_balance': newDue},
          where: 'id = ?',
          whereArgs: [customerId],
        );

        // Record transaction
        final transaction = CustomerTransaction(
          customerId: customerId,
          type: 'PAYMENT',
          amount: amount,
          date: DateTime.now().toIso8601String(),
          description: description.isNotEmpty ? description : 'Due collection payment received',
        );
        await txn.insert('customer_transactions', transaction.toMap());
      });

      await fetchCustomers();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<List<CustomerTransaction>> getCustomerLedger(int customerId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'customer_transactions',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => CustomerTransaction.fromMap(map)).toList();
  }

  // --- Supplier Operations ---
  Future<bool> addSupplier(Supplier supplier) async {
    final db = await _dbHelper.database;
    try {
      await db.insert('suppliers', supplier.toMap());
      await fetchSuppliers();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateSupplier(Supplier supplier) async {
    final db = await _dbHelper.database;
    try {
      await db.update(
        'suppliers',
        supplier.toMap(),
        where: 'id = ?',
        whereArgs: [supplier.id],
      );
      await fetchSuppliers();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> recordSupplierPayment(int supplierId, double amount, String description) async {
    final db = await _dbHelper.database;
    try {
      await db.transaction((txn) async {
        // Fetch current supplier
        final List<Map<String, dynamic>> maps = await txn.query(
          'suppliers',
          where: 'id = ?',
          whereArgs: [supplierId],
        );
        if (maps.isEmpty) throw Exception('Supplier not found');

        final supplier = Supplier.fromMap(maps.first);
        final newDue = supplier.dueBalance - amount;

        // Update balance
        await txn.update(
          'suppliers',
          {'due_balance': newDue},
          where: 'id = ?',
          whereArgs: [supplierId],
        );

        // Record transaction
        final transaction = SupplierTransaction(
          supplierId: supplierId,
          type: 'PAYMENT',
          amount: amount,
          date: DateTime.now().toIso8601String(),
          description: description.isNotEmpty ? description : 'Payment made to supplier',
        );
        await txn.insert('supplier_transactions', transaction.toMap());
      });

      await fetchSuppliers();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<List<SupplierTransaction>> getSupplierLedger(int supplierId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'supplier_transactions',
      where: 'supplier_id = ?',
      whereArgs: [supplierId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => SupplierTransaction.fromMap(map)).toList();
  }
}
