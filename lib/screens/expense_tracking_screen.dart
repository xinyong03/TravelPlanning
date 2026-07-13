import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'add_expense_screen.dart';
import 'expense_details_screen.dart';

class ExpenseTrackingScreen extends StatefulWidget {
  final String tripId;

  const ExpenseTrackingScreen({super.key, required this.tripId});

  @override
  State<ExpenseTrackingScreen> createState() => _ExpenseTrackingScreenState();
}

class _ExpenseTrackingScreenState extends State<ExpenseTrackingScreen> {
  final Color greenAccent = const Color(0xFF10B981);
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color borderLight = const Color(0xFFF1F5F9);

  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Accommodation', 'Food & Dining', 'Transport', 'Attractions', 'Others'];

  List<Map<String, dynamic>> _expenses = [];
  bool _isLoading = true;

  // Grouped by date for display
  Map<String, List<Map<String, dynamic>>> _groupedExpenses = {};

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() => _isLoading = true);
    final expenses = await SupabaseService.getExpenses(widget.tripId);
    if (mounted) {
      setState(() {
        _expenses = expenses;
        _groupedExpenses = _groupByDate(expenses);
        _isLoading = false;
      });
    }
  }

  Map<String, List<Map<String, dynamic>>> _groupByDate(List<Map<String, dynamic>> expenses) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final expense in expenses) {
      try {
        final date = DateTime.parse(expense['expense_date'].toString());
        final key = '${date.day} ${_monthName(date.month)} ${date.year}';
        grouped.putIfAbsent(key, () => []);
        grouped[key]!.add(expense);
      } catch (_) {
        grouped.putIfAbsent('Unknown Date', () => []);
        grouped['Unknown Date']!.add(expense);
      }
    }
    return grouped;
  }

  List<Map<String, dynamic>> get _filteredExpenses {
    if (_selectedFilter == 'All') return _expenses;
    return _expenses.where((e) => e['category'] == _selectedFilter).toList();
  }

  Map<String, List<Map<String, dynamic>>> get _filteredGrouped {
    if (_selectedFilter == 'All') return _groupedExpenses;
    return _groupByDate(_filteredExpenses);
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  IconData _categoryIcon(String? category) {
    switch (category) {
      case 'Accommodation': return Icons.hotel_outlined;
      case 'Food & Dining': return Icons.restaurant_outlined;
      case 'Transport': return Icons.flight_takeoff;
      case 'Attractions': return Icons.confirmation_num_outlined;
      default: return Icons.receipt_outlined;
    }
  }

  Color _categoryIconColor(String? category) {
    switch (category) {
      case 'Accommodation': return const Color(0xFF8B5CF6);
      case 'Food & Dining': return const Color(0xFFF59E0B);
      case 'Transport': return const Color(0xFF10B981);
      case 'Attractions': return const Color(0xFF3B82F6);
      default: return const Color(0xFF64748B);
    }
  }

  Color _categoryBgColor(String? category) {
    switch (category) {
      case 'Accommodation': return const Color(0xFFEDE9FE);
      case 'Food & Dining': return const Color(0xFFFEF3C7);
      case 'Transport': return const Color(0xFFD1FAE5);
      case 'Attractions': return const Color(0xFFDBEAFE);
      default: return const Color(0xFFF1F5F9);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Expense Tracking',
          style: TextStyle(color: darkText, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF64748B)),
            onPressed: _loadExpenses,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: _filters.map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedFilter = filter),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? greenAccent : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? Colors.white : greyText,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
                : _filteredGrouped.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.receipt_long_outlined, size: 64, color: Color(0xFFCBD5E1)),
                            const SizedBox(height: 16),
                            const Text(
                              'No expenses yet!',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap + below to add your first expense.',
                              style: TextStyle(fontSize: 13, color: greyText),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _filteredGrouped.keys.length,
                        itemBuilder: (context, index) {
                          final dateKey = _filteredGrouped.keys.elementAt(index);
                          final dayExpenses = _filteredGrouped[dateKey]!;
                          final total = dayExpenses.fold<double>(
                              0, (sum, e) => sum + (double.tryParse(e['amount'].toString()) ?? 0));
                          return _buildDayCard(dateKey, dayExpenses, total);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: greenAccent,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddExpenseScreen(tripId: widget.tripId),
            ),
          );
          if (result == true) _loadExpenses(); // Refresh if expense was saved
        },
      ),
    );
  }

  Widget _buildDayCard(String dateLabel, List<Map<String, dynamic>> expenses, double total) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(dateLabel,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkText)),
                Text(
                  'RM ${total.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkText),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          ...expenses.map((expense) => _buildExpenseRow(expense)).toList(),

          // Add Expense button
          InkWell(
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddExpenseScreen(tripId: widget.tripId),
                ),
              );
              if (result == true) _loadExpenses();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, color: greenAccent, size: 18),
                  const SizedBox(width: 4),
                  Text('Add Expense',
                      style: TextStyle(color: greenAccent, fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseRow(Map<String, dynamic> expense) {
    final category = expense['category'] as String?;
    final amount = double.tryParse(expense['amount'].toString()) ?? 0.0;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ExpenseDetailsScreen(expense: expense)),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _categoryBgColor(category),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_categoryIcon(category), color: _categoryIconColor(category), size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense['title'] ?? '',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    category ?? '',
                    style: TextStyle(fontSize: 11, color: greyText),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'RM ${amount.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkText),
                ),
                const SizedBox(height: 4),
                if (expense['expense_date'] != null)
                  Text(
                    _formatTime(expense['expense_date'].toString()),
                    style: TextStyle(fontSize: 11, color: greyText),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $period';
    } catch (_) {
      return '';
    }
  }
}
