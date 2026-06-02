import 'package:flutter/material.dart';
import '../core/database/db_helper.dart';
import '../data/models/sale.dart';
import '../data/models/sale_item.dart';
import '../data/models/stock_movement.dart';
import '../data/models/customer_transaction.dart';
import '../data/models/product.dart';

class SalesProvider extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper();
  bool _isLoading = false;

  // Active POS cart items in-memory
  // Format: {productId: {'product': Product, 'quantity': double, 'customPrice': double}}
  final Map<int, Map<String, dynamic>> _cart = {};

  bool get isLoading => _isLoading;
  Map<int, Map<String, dynamic>> get cart => _cart;

  double get cartSubtotal {
    double sum = 0.0;
    _cart.forEach((id, item) {
      final double qty = item['quantity'];
      final double price = item['customPrice'];
      sum += qty * price;
    });
    return sum;
  }

  void addToCart(Product product, double quantity, [double? customPrice]) {
    final finalPrice = customPrice ?? product.salePrice;
    if (_cart.containsKey(product.id)) {
      final existingQty = _cart[product.id]!['quantity'] as double;
      _cart[product.id]!['quantity'] = existingQty + quantity;
      _cart[product.id]!['customPrice'] = finalPrice;
    } else {
      _cart[product.id!] = {
        'product': product,
        'quantity': quantity,
        'customPrice': finalPrice,
      };
    }
    notifyListeners();
  }

  void updateCartQuantity(int productId, double quantity) {
    if (_cart.containsKey(productId)) {
      if (quantity <= 0) {
        _cart.remove(productId);
      } else {
        _cart[productId]!['quantity'] = quantity;
      }
      notifyListeners();
    }
  }

  void updateCartPrice(int productId, double price) {
    if (_cart.containsKey(productId)) {
      _cart[productId]!['customPrice'] = price;
      notifyListeners();
    }
  }

  void removeFromCart(int productId) {
    _cart.remove(productId);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  Future<int?> checkout({
    required int? customerId,
    required double discount,
    required double paidAmount,
    required double dueAmount,
  }) async {
    _isLoading = true;
    notifyListeners();

    if (_cart.isEmpty) {
      _isLoading = false;
      notifyListeners();
      return null;
    }

    final db = await _dbHelper.database;
    int? saleId;

    try {
      await db.transaction((txn) async {
        final dateStr = DateTime.now().toIso8601String();

        // 1. Calculate Gross Total & Total Profit
        double totalAmount = 0.0;
        double totalProfit = 0.0;
        
        List<Map<String, dynamic>> itemsToInsert = [];

        for (var entry in _cart.entries) {
          final item = entry.value;
          final Product product = item['product'];
          final double quantity = item['quantity'];
          final double customPrice = item['customPrice'];

          final double buyPrice = product.buyPrice;
          final double itemProfit = (customPrice - buyPrice) * quantity;

          totalAmount += quantity * customPrice;
          totalProfit += itemProfit;

          itemsToInsert.add({
            'product_id': product.id!,
            'quantity': quantity,
            'buy_price': buyPrice,
            'sale_price': customPrice,
            'profit': itemProfit,
          });
        }

        final grandTotal = totalAmount - discount;
        final netProfit = totalProfit - discount; // Subtract general invoice discount from profit

        // 2. Create Sale Master Record
        final sale = Sale(
          customerId: customerId,
          saleDate: dateStr,
          totalAmount: totalAmount,
          discount: discount,
          grandTotal: grandTotal,
          paidAmount: paidAmount,
          dueAmount: dueAmount,
          profit: netProfit,
        );
        saleId = await txn.insert('sales', sale.toMap());

        // 3. Insert Sale Items, update stock and log movements
        for (var itemMap in itemsToInsert) {
          final saleItem = SaleItem(
            saleId: saleId!,
            productId: itemMap['product_id'],
            quantity: itemMap['quantity'],
            buyPrice: itemMap['buy_price'],
            salePrice: itemMap['sale_price'],
            profit: itemMap['profit'],
          );
          await txn.insert('sale_items', saleItem.toMap());

          // Get current stock
          final List<Map<String, dynamic>> prodMap = await txn.query(
            'products',
            columns: ['stock'],
            where: 'id = ?',
            whereArgs: [itemMap['product_id']],
          );
          double currentStock = 0.0;
          if (prodMap.isNotEmpty) {
            currentStock = (prodMap.first['stock'] as num).toDouble();
          }

          // Deduct stock
          await txn.update(
            'products',
            {'stock': currentStock - itemMap['quantity']},
            where: 'id = ?',
            whereArgs: [itemMap['product_id']],
          );

          // Stock movement log
          final movement = StockMovement(
            productId: itemMap['product_id'],
            quantity: itemMap['quantity'],
            type: 'OUT_SALE',
            date: dateStr,
            description: 'Sold in invoice (ID: $saleId)',
          );
          await txn.insert('stock_movements', movement.toMap());
        }

        // 4. Update Customer Ledger/Balance
        if (customerId != null) {
          final custTx = CustomerTransaction(
            customerId: customerId,
            type: 'SALE',
            amount: grandTotal,
            date: dateStr,
            referenceId: saleId,
            description: 'Invoice generated. Subtotal: $totalAmount, Discount: $discount, Paid: $paidAmount, Due: $dueAmount',
          );
          await txn.insert('customer_transactions', custTx.toMap());

          if (paidAmount > 0) {
            final payTx = CustomerTransaction(
              customerId: customerId,
              type: 'PAYMENT',
              amount: paidAmount,
              date: dateStr,
              referenceId: saleId,
              description: 'Cash payment received on checkout',
            );
            await txn.insert('customer_transactions', payTx.toMap());
          }

          // Update customer due balance
          if (dueAmount != 0) {
            final List<Map<String, dynamic>> custMap = await txn.query(
              'customers',
              columns: ['due_balance'],
              where: 'id = ?',
              whereArgs: [customerId],
            );
            double currentDue = 0.0;
            if (custMap.isNotEmpty) {
              currentDue = (custMap.first['due_balance'] as num).toDouble();
            }

            await txn.update(
              'customers',
              {'due_balance': currentDue + dueAmount},
              where: 'id = ?',
              whereArgs: [customerId],
            );
          }
        }
      });

      _cart.clear();
      _isLoading = false;
      notifyListeners();
      return saleId;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getSalesHistory() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT s.*, c.name as customer_name, c.phone as customer_phone
      FROM sales s
      LEFT JOIN customers c ON s.customer_id = c.id
      ORDER BY s.sale_date DESC
    ''');
    return maps;
  }

  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT si.*, p.name as product_name, p.unit as product_unit
      FROM sale_items si
      INNER JOIN products p ON si.product_id = p.id
      WHERE si.sale_id = ?
    ''', [saleId]);
    return maps;
  }
}
