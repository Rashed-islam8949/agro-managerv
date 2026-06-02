import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../providers/sales_provider.dart';
import '../../../../providers/purchase_provider.dart';
import '../../../../providers/people_provider.dart';
import '../../../../providers/shop_provider.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  List<Map<String, dynamic>> _sales = [];
  List<Map<String, dynamic>> _purchases = [];

  double _dailySales = 0.0;
  double _weeklySales = 0.0;
  double _monthlySales = 0.0;
  
  double _dailyProfit = 0.0;
  double _weeklyProfit = 0.0;
  double _monthlyProfit = 0.0;

  double _totalPurchases = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadReportData();
  }

  Future<void> _loadReportData() async {
    setState(() => _isLoading = true);

    final salesProv = Provider.of<SalesProvider>(context, listen: false);
    final purchaseProv = Provider.of<PurchaseProvider>(context, listen: false);

    _sales = await salesProv.getSalesHistory();
    _purchases = await purchaseProv.getPurchaseHistory();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    final thirtyDaysAgo = today.subtract(const Duration(days: 30));

    // Reset accumulators
    _dailySales = 0.0;
    _weeklySales = 0.0;
    _monthlySales = 0.0;
    _dailyProfit = 0.0;
    _weeklyProfit = 0.0;
    _monthlyProfit = 0.0;
    _totalPurchases = 0.0;

    // Calculate Sales & Profits
    for (var s in _sales) {
      final date = DateTime.tryParse(s['sale_date']) ?? now;
      final total = (s['grand_total'] as num).toDouble();
      final profit = (s['profit'] as num).toDouble();

      if (date.isAfter(today) || date.isAtSameMomentAs(today)) {
        _dailySales += total;
        _dailyProfit += profit;
      }
      if (date.isAfter(sevenDaysAgo)) {
        _weeklySales += total;
        _weeklyProfit += profit;
      }
      if (date.isAfter(thirtyDaysAgo)) {
        _monthlySales += total;
        _monthlyProfit += profit;
      }
    }

    // Calculate Purchases total
    for (var p in _purchases) {
      _totalPurchases += (p['total_amount'] as num).toDouble();
    }

    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildSummaryCard({
    required String title,
    required String salesVal,
    required String profitVal,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border(left: BorderSide(color: color, width: 6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Billing', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(
                      salesVal,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Net Profit', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(
                      profitVal,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shop = context.watch<ShopProvider>().profile!;
    final peopleProv = context.watch<PeopleProvider>();

    final cur = shop.currency;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytical Sheets'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: theme.colorScheme.primary,
          labelColor: theme.colorScheme.primary,
          tabs: const [
            Tab(icon: Icon(Icons.analytics), text: 'Profits & Sales'),
            Tab(icon: Icon(Icons.history), text: 'Invoices History'),
          ],
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Profit & Sales Metrics summary
                  RefreshIndicator(
                    onRefresh: _loadReportData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Sales & Profit summaries
                          _buildSummaryCard(
                            title: 'TODAY\'S METRICS',
                            salesVal: '$cur ${_dailySales.toStringAsFixed(1)}',
                            profitVal: '$cur ${_dailyProfit.toStringAsFixed(1)}',
                            color: Colors.teal,
                          ),
                          const SizedBox(height: 8),
                          _buildSummaryCard(
                            title: 'WEEKLY METRICS (LAST 7 DAYS)',
                            salesVal: '$cur ${_weeklySales.toStringAsFixed(1)}',
                            profitVal: '$cur ${_weeklyProfit.toStringAsFixed(1)}',
                            color: Colors.indigo,
                          ),
                          const SizedBox(height: 8),
                          _buildSummaryCard(
                            title: 'MONTHLY METRICS (LAST 30 DAYS)',
                            salesVal: '$cur ${_monthlySales.toStringAsFixed(1)}',
                            profitVal: '$cur ${_monthlyProfit.toStringAsFixed(1)}',
                            color: Colors.purple,
                          ),
                          const SizedBox(height: 24),

                          // 2. Outstanding Balance Sheets
                          Text(
                            'CREDIT & LIQUID DEBTS',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Total Customer Outstanding (Receivables)'),
                                      Text(
                                        '$cur ${peopleProv.totalCustomerDues.toStringAsFixed(1)}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Total Supplier Payable (Liability)'),
                                      Text(
                                        '$cur ${peopleProv.totalSupplierDues.toStringAsFixed(1)}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Accumulated Purchases (Expenditure)'),
                                      Text(
                                        '$cur ${_totalPurchases.toStringAsFixed(1)}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Tab 2: Full Sales invoices history list
                  RefreshIndicator(
                    onRefresh: _loadReportData,
                    child: _sales.isEmpty
                        ? const Center(child: Text('No sales invoices captured yet.'))
                        : ListView.builder(
                            itemCount: _sales.length,
                            itemBuilder: (context, index) {
                              final s = _sales[index];
                              final dateStr = DateFormat('dd MMM yyyy, hh:mm a')
                                  .format(DateTime.tryParse(s['sale_date']) ?? DateTime.now());
                              
                              final double due = (s['due_amount'] as num).toDouble();

                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: theme.colorScheme.primary.withOpacity(0.08),
                                    child: Icon(Icons.receipt_long, color: theme.colorScheme.primary),
                                  ),
                                  title: Text(
                                    'INV #INV-${s['id']} | ${s['customer_name'] ?? "Walk-in Customer"}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  subtitle: Text(
                                    'Date: $dateStr\nPaid: $cur ${s['paid_amount']} | Due: $cur $due',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: Text(
                                    '$cur ${s['grand_total']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: due > 0 ? Colors.red : Colors.green,
                                    ),
                                  ),
                                  isThreeLine: true,
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
