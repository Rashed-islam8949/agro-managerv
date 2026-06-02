import 'package:flutter/material.dart';
import '../core/database/db_helper.dart';
import '../data/models/product.dart';
import '../data/models/stock_movement.dart';

class ProductProvider extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper();
  List<Product> _products = [];
  bool _isLoading = false;

  List<Product> get products => _products;
  bool get isLoading => _isLoading;

  List<Product> get lowStockProducts =>
      _products.where((p) => p.isLowStock).toList();

  List<Product> get expiredProducts =>
      _products.where((p) => p.isExpired).toList();

  List<Product> get nearExpiryProducts =>
      _products.where((p) => p.isNearExpiry).toList();

  double get totalInventoryValue {
    return _products.fold(0.0, (sum, p) => sum + (p.buyPrice * p.stock));
  }

  Future<void> fetchProducts() async {
    _isLoading = true;
    notifyListeners();

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('products', orderBy: 'name ASC');

    _products = maps.map((map) => Product.fromMap(map)).toList();
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addProduct(Product product) async {
    final db = await _dbHelper.database;
    try {
      await db.transaction((txn) async {
        final id = await txn.insert('products', product.toMap());
        
        // Register initial stock movement if stock > 0
        if (product.stock > 0) {
          final movement = StockMovement(
            productId: id,
            quantity: product.stock,
            type: 'ADJUSTMENT_IN',
            date: DateTime.now().toIso8601String(),
            description: 'Initial stock setup',
          );
          await txn.insert('stock_movements', movement.toMap());
        }
      });
      
      await fetchProducts();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateProduct(Product product) async {
    final db = await _dbHelper.database;
    try {
      await db.transaction((txn) async {
        // Fetch old product to see stock difference
        final List<Map<String, dynamic>> maps = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [product.id],
        );
        if (maps.isNotEmpty) {
          final oldProduct = Product.fromMap(maps.first);
          final diff = product.stock - oldProduct.stock;
          
          if (diff != 0) {
            final movement = StockMovement(
              productId: product.id!,
              quantity: diff.abs(),
              type: diff > 0 ? 'ADJUSTMENT_IN' : 'ADJUSTMENT_OUT',
              date: DateTime.now().toIso8601String(),
              description: 'Stock updated manually',
            );
            await txn.insert('stock_movements', movement.toMap());
          }
        }
        
        await txn.update(
          'products',
          product.toMap(),
          where: 'id = ?',
          whereArgs: [product.id],
        );
      });

      await fetchProducts();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteProduct(int id) async {
    final db = await _dbHelper.database;
    try {
      await db.delete('products', where: 'id = ?', whereArgs: [id]);
      await fetchProducts();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<List<StockMovement>> getStockMovements(int productId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'stock_movements',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => StockMovement.fromMap(map)).toList();
  }
}
