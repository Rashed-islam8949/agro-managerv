import 'package:flutter/material.dart';
import '../core/database/db_helper.dart';
import '../data/models/purchase.dart';
import '../data/models/purchase_item.dart';
import '../data/models/stock_movement.dart';
import '../data/models/supplier_transaction.dart';
import '../data/models/product.dart';

class PurchaseProvider extends ChangeNotifier {
  final DbHelper _dbHelper = DbHelper();
  bool _isLoading = false;

  bool get isLoading => _isLoading;

  Future<bool> createPurchase({
    required int supplierId,
    required double totalAmount,
    required double paidAmount,
    required double dueAmount,
    required List<Map<String, dynamic>> items, // [{'product': Product, 'quantity': double, 'buyPrice': double}]
  }) async {
    _isLoading = true;
    notifyListeners();

    final db = await _dbHelper.database;
    try {
      await db.transaction((txn) async {
        final dateStr = DateTime.now().toIso8601String();

        // 1. Create Purchase record
        final purchase = Purchase(
          supplierId: supplierId,
          purchaseDate: dateStr,
          totalAmount: totalAmount,
          paidAmount: paidAmount,
          dueAmount: dueAmount,
        );
        final purchaseId = await txn.insert('purchases', purchase.toMap());

        // 2. Loop through purchased items
        for (var item in items) {
          final Product product = item['product'];
          final double quantity = item['quantity'];
          final double buyPrice = item['buyPrice'];

          // Insert purchase item detail
          final pItem = PurchaseItem(
            purchaseId: purchaseId,
            productId: product.id!,
            quantity: quantity,
            buyPrice: buyPrice,
          );
          await txn.insert('purchase_items', pItem.toMap());

          // Fetch current stock
          final List<Map<String, dynamic>> prodMap = await txn.query(
            'products',
            columns: ['stock'],
            where: 'id = ?',
            whereArgs: [product.id],
          );
          double currentStock = 0.0;
          if (prodMap.isNotEmpty) {
            currentStock = (prodMap.first['stock'] as num).toDouble();
          }

          // Update product stock and update buy price to the latest price!
          await txn.update(
            'products',
            {
              'stock': currentStock + quantity,
              'buy_price': buyPrice, // Update the default buy price to latest cost
            },
            where: 'id = ?',
            whereArgs: [product.id],
          );

          // Log stock movement
          final movement = StockMovement(
            productId: product.id!,
            quantity: quantity,
            type: 'IN_PURCHASE',
            date: dateStr,
            description: 'Purchased from supplier (ID: $supplierId)',
          );
          await txn.insert('stock_movements', movement.toMap());
        }

        // 3. Create supplier transaction ledger entry (Debit/Credit balance log)
        final supTx = SupplierTransaction(
          supplierId: supplierId,
          type: 'PURCHASE',
          amount: totalAmount,
          date: dateStr,
          referenceId: purchaseId,
          description: 'Purchase invoice recorded. Total: $totalAmount, Paid: $paidAmount, Due: $dueAmount',
        );
        await txn.insert('supplier_transactions', supTx.toMap());

        // If there's a payment made, record it as a PAYMENT transaction
        if (paidAmount > 0) {
          final payTx = SupplierTransaction(
            supplierId: supplierId,
            type: 'PAYMENT',
            amount: paidAmount,
            date: dateStr,
            referenceId: purchaseId,
            description: 'Cash payment applied to purchase invoice',
          );
          await txn.insert('supplier_transactions', payTx.toMap());
        }

        // 4. Update Supplier Due Balance
        if (dueAmount != 0) {
          final List<Map<String, dynamic>> supMap = await txn.query(
            'suppliers',
            columns: ['due_balance'],
            where: 'id = ?',
            whereArgs: [supplierId],
          );
          double currentDue = 0.0;
          if (supMap.isNotEmpty) {
            currentDue = (supMap.first['due_balance'] as num).toDouble();
          }

          await txn.update(
            'suppliers',
            {'due_balance': currentDue + dueAmount},
            where: 'id = ?',
            whereArgs: [supplierId],
          );
        }
      });

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getPurchaseHistory() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT p.*, s.name as supplier_name
      FROM purchases p
      INNER JOIN suppliers s ON p.supplier_id = s.id
      ORDER BY p.purchase_date DESC
    ''');
    return maps;
  }
}
