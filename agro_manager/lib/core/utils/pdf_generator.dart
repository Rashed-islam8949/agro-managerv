import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../data/models/shop_profile.dart';
import '../../data/models/sale.dart';

class PdfGenerator {
  static Future<void> generateAndPrintInvoice({
    required ShopProfile shop,
    required Sale sale,
    required Map<String, dynamic>? customer,
    required List<Map<String, dynamic>> items,
  }) async {
    final pdf = pw.Document();

    final dateFormatted = DateFormat('dd MMM yyyy, hh:mm a')
        .format(DateTime.tryParse(sale.saleDate) ?? DateTime.now());

    // Load logo bytes if available
    pw.ImageProvider? logoImage;
    if (shop.logoPath != null && shop.logoPath!.isNotEmpty) {
      final file = File(shop.logoPath!);
      if (await file.exists()) {
        logoImage = pw.MemoryImage(await file.readAsBytes());
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header: Shop Name & Details
            pw.Row(
              mainpw.MainAxisAlignment.spaceBetween,
              crosspw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crosspw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      shop.shopName.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#0F9D58'),
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(shop.businessType,
                        style: const pw.TextStyle(fontSize: 12)),
                    pw.Text('Owner: ${shop.ownerName}',
                        style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('Address: ${shop.address}',
                        style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('Mobile: ${shop.mobile}',
                        style: const pw.TextStyle(fontSize: 10)),
                    if (shop.whatsapp != null && shop.whatsapp!.isNotEmpty)
                      pw.Text('WhatsApp: ${shop.whatsapp}',
                          style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
                if (logoImage != null)
                  pw.Container(
                    width: 60,
                    height: 60,
                    child: pw.Image(logoImage),
                  )
                else
                  // Premium Green Circle SVG Placeholder representing Agro Leaf
                  pw.Container(
                    width: 50,
                    height: 50,
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.green,
                      shape: pw.BoxShape.circle,
                    ),
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      '🌿',
                      style: const pw.TextStyle(fontSize: 24),
                    ),
                  ),
              ],
            ),

            pw.Divider(thickness: 1, color: PdfColors.grey300),
            pw.SizedBox(height: 16),

            // Invoice & Customer Info
            pw.Row(
              mainpw.MainAxisAlignment.spaceBetween,
              crosspw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crosspw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'INVOICE TO:',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      customer != null ? customer['name'] : 'Walk-in Customer',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (customer != null) ...[
                      pw.Text('Phone: ${customer['phone']}',
                          style: const pw.TextStyle(fontSize: 10)),
                      if (customer['address'] != null)
                        pw.Text('Address: ${customer['address']}',
                            style: const pw.TextStyle(fontSize: 10)),
                    ],
                  ],
                ),
                pw.Column(
                  crosspw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'INVOICE DETAILS:',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text('Invoice ID: #INV-${sale.id}',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text('Date: $dateFormatted',
                        style: const pw.TextStyle(fontSize: 10)),
                    pw.Text(
                      'Status: ${sale.dueAmount <= 0 ? 'PAID' : 'DUE'}',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        color: sale.dueAmount <= 0 ? PdfColors.green : PdfColors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            pw.SizedBox(height: 24),

            // Items Table
            pw.TableHelper.fromTextArray(
              headers: ['#', 'Product Description', 'Qty', 'Unit Price', 'Total'],
              data: List.generate(items.length, (index) {
                final item = items[index];
                return [
                  (index + 1).toString(),
                  '${item['product_name']} (${item['product_unit']})',
                  item['quantity'].toString(),
                  '${shop.currency} ${item['sale_price']}',
                  '${shop.currency} ${(item['quantity'] * item['sale_price']).toStringAsFixed(2)}',
                ];
              }),
              border: pw.TableBorder.all(color: PdfColors.grey300),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF0F9D58),
              ),
              cellAlignment: pw.Alignment.centerLeft,
              cellAlignments: {
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerRight,
                4: pw.Alignment.centerRight,
              },
            ),

            pw.SizedBox(height: 20),

            // Summary Totals
            pw.Row(
              mainpw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crosspw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Thank you for shopping with us!',
                        style: pw.TextStyle(
                            fontSize: 10, fontStyle: pw.FontStyle.italic)),
                    pw.Text('Return Policy: Expiry check is done on delivery.',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                  ],
                ),
                pw.Container(
                  width: 200,
                  child: pw.Column(
                    children: [
                      _buildSummaryRow('Subtotal:', sale.totalAmount, shop.currency),
                      if (sale.discount > 0)
                        _buildSummaryRow('Discount:', sale.discount, shop.currency, isDiscount: true),
                      pw.Divider(thickness: 1, color: PdfColors.grey300),
                      _buildSummaryRow('Grand Total:', sale.grandTotal, shop.currency, isBold: true),
                      _buildSummaryRow('Paid Amount:', sale.paidAmount, shop.currency),
                      _buildSummaryRow('Due Balance:', sale.dueAmount, shop.currency,
                          isDue: true, isBold: true),
                    ],
                  ),
                ),
              ],
            ),
          ];
        },
      ),
    );

    // Direct Printing or Save UI prompt
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Invoice_#INV-${sale.id}.pdf',
    );
  }

  static pw.Widget _buildSummaryRow(
    String label,
    double value,
    String currency, {
    bool isBold = false,
    bool isDiscount = false,
    bool isDue = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      pw.Row(
        mainpw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            '${isDiscount ? "-" : ""}$currency ${value.toStringAsFixed(2)}',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isDiscount
                  ? PdfColors.red
                  : isDue && value > 0
                      ? PdfColors.red
                      : PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }
}
