import 'package:flutter/material.dart';
import 'edit_expense_screen.dart';
import '../services/supabase_service.dart';
import 'package:intl/intl.dart';

class ExpenseDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> expense; const ExpenseDetailsScreen({super.key, required this.expense});

  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color borderLight = const Color(0xFFF1F5F9);

  @override
  Widget build(BuildContext context) {
    final String title = expense['title'] ?? 'Expense';
    final String category = expense['category'] ?? 'Others';
    final double amount = double.tryParse(expense['amount']?.toString() ?? '0') ?? 0.0;
    
    IconData getIconForCategory(String cat) {
      if (cat.contains('Accommodation') || cat.contains('Hotel')) return Icons.hotel_outlined;
      if (cat.contains('Food') || cat.contains('Dining')) return Icons.restaurant_outlined;
      if (cat.contains('Transport')) return Icons.directions_bus_outlined;
      if (cat.contains('Attraction') || cat.contains('Activity')) return Icons.local_activity_outlined;
      if (cat.contains('Shopping')) return Icons.shopping_bag_outlined;
      return Icons.more_horiz;
    }
    
    Color getColorForCategory(String cat) {
      if (cat.contains('Accommodation') || cat.contains('Hotel')) return const Color(0xFF3B82F6);
      if (cat.contains('Food') || cat.contains('Dining')) return const Color(0xFFF59E0B);
      if (cat.contains('Transport')) return const Color(0xFF8B5CF6);
      if (cat.contains('Attraction') || cat.contains('Activity')) return const Color(0xFFEC4899);
      if (cat.contains('Shopping')) return const Color(0xFF10B981);
      return const Color(0xFF64748B);
    }
    
    Color getBgColorForCategory(String cat) {
      if (cat.contains('Accommodation') || cat.contains('Hotel')) return const Color(0xFFEFF6FF);
      if (cat.contains('Food') || cat.contains('Dining')) return const Color(0xFFFFF7ED);
      if (cat.contains('Transport')) return const Color(0xFFF5F3FF);
      if (cat.contains('Attraction') || cat.contains('Activity')) return const Color(0xFFFDF2F8);
      if (cat.contains('Shopping')) return const Color(0xFFECFDF5);
      return const Color(0xFFF1F5F9);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Expense Details',
          style: TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.edit_outlined, color: darkText),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => EditExpenseScreen(expense: expense)),
              );
              if (result == true) {
                Navigator.pop(context, true); // Pop back to tracking screen to refresh
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Expense'),
                  content: const Text('Are you sure you want to delete this expense? This action cannot be undone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
              
              if (confirm == true) {
                final success = await SupabaseService.deleteExpense(expense['id'].toString());
                if (success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense deleted')));
                  Navigator.pop(context, true); // Pop back to tracking screen to refresh
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to delete expense')));
                }
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Main Details Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderLight, width: 1.5),
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: getBgColorForCategory(category),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          getIconForCategory(category),
                          color: getColorForCategory(category),
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: darkText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              category,
                              style: TextStyle(
                                fontSize: 12,
                                color: greyText,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'RM ${amount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: darkText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: Color(0xFFF1F5F9), thickness: 1),
                  const SizedBox(height: 20),
                  _buildDetailRow('Date & Time', expense['expense_date'] != null ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(expense['expense_date'].toString()).toLocal()) : 'N/A'),
                  const SizedBox(height: 16),
                  _buildDetailRow('Category', category),
                  const SizedBox(height: 16),
                  _buildDetailRow('Payment Method', expense['payment_method']?.toString() ?? 'N/A'),
                  const SizedBox(height: 16),
                  _buildDetailRow('Trip', 'Trip ID: ${expense['trip_id']}'), // Could fetch trip name but ID works for now
                  const SizedBox(height: 16),
                  _buildDetailRow('Day', 'N/A'), // Require fetching itinerary to know day
                  const SizedBox(height: 16),
                  _buildDetailRow('Notes', expense['notes']?.toString().isNotEmpty == true ? expense['notes'] : 'No notes'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(height: 24),

            // History Section
            Text(
              'History',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderLight, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Created',
                    style: TextStyle(fontSize: 13, color: greyText),
                  ),
                  Text(
                    expense['created_at'] != null ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(expense['created_at'].toString()).toLocal()) : 'N/A',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: darkText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: greyText,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ),
      ],
    );
  }
}
