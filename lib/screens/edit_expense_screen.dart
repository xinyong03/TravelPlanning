import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class EditExpenseScreen extends StatefulWidget {
  final Map<String, dynamic> expense;

  const EditExpenseScreen({super.key, required this.expense});

  @override
  State<EditExpenseScreen> createState() => _EditExpenseScreenState();
}

class _EditExpenseScreenState extends State<EditExpenseScreen> {
  final Color greenAccent = const Color(0xFF10B981);
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color borderLight = const Color(0xFFE2E8F0);

  final _expenseNameController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  String _selectedCategory = 'Food & Dining';
  String _paymentMethod = 'Cash';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _expenseNameController.text = widget.expense['title'] ?? '';
    _amountController.text = widget.expense['amount']?.toString() ?? '';
    _notesController.text = widget.expense['notes'] ?? '';
    
    if (widget.expense['category'] != null) {
      _selectedCategory = widget.expense['category'];
    }
    if (widget.expense['payment_method'] != null) {
      _paymentMethod = widget.expense['payment_method'];
    }
    if (widget.expense['expense_date'] != null) {
      try {
        _selectedDate = DateTime.parse(widget.expense['expense_date'].toString()).toLocal();
      } catch (_) {}
    }
  }

  @override  void dispose() {
    _expenseNameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(primary: greenAccent),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _updateExpense() async {
    if (_expenseNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an expense name.')),
      );
      return;
    }

    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final success = await SupabaseService.updateExpense(expenseId: widget.expense['id'].toString(),
      title: _expenseNameController.text.trim(),
      category: _selectedCategory,
      amount: amount,
      paymentMethod: _paymentMethod,
      expenseDate: _selectedDate,
      notes: _notesController.text.isNotEmpty ? _notesController.text.trim() : null,
    );

    if (mounted) setState(() => _isLoading = false);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense updated!')),
        );
        Navigator.pop(context, true); // Return true to signal a refresh
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update expense. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Edit Expense',
          style: TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Category'),
                  _buildDropdown(
                    value: _selectedCategory,
                    items: ['Food & Dining', 'Accommodation', 'Transport', 'Attractions', 'Shopping', 'Others'],
                    iconBuilder: (item) => _getCategoryStyle(item)['icon'],
                    colorBuilder: (item) => _getCategoryStyle(item)['iconColor'],
                    onChanged: (val) => setState(() => _selectedCategory = val!),
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Expense Name'),
                  _buildTextField(
                    controller: _expenseNameController,
                    hint: 'Lunch at Myeongdong',
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Amount (RM)'),
                  _buildTextField(
                    controller: _amountController,
                    hint: '45.00',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Date'),
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderLight),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_outlined, color: greenAccent, size: 20),
                          const SizedBox(width: 12),
                          Text(
                            '${_selectedDate.day} ${_monthName(_selectedDate.month)} ${_selectedDate.year}',
                            style: TextStyle(fontSize: 14, color: darkText, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Payment Method'),
                  _buildDropdown(
                    value: _paymentMethod,
                    icon: Icons.credit_card_outlined,
                    iconColor: greyText,
                    items: ['Cash', 'Credit Card', 'Debit Card', 'E-Wallet'],
                    onChanged: (val) => setState(() => _paymentMethod = val!),
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Notes (Optional)'),
                  _buildTextField(
                    controller: _notesController,
                    hint: 'Korean street food lunch',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // Sticky Bottom Button
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  offset: const Offset(0, -4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _updateExpense,
                style: ElevatedButton.styleFrom(
                  backgroundColor: greenAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'Save Changes',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: darkText,
        ),
      ),
    );
  }

  Map<String, dynamic> _getCategoryStyle(String name) {
    name = name.toLowerCase();
    if (name.contains('accommodation') || name.contains('hotel')) {
      return {'icon': Icons.hotel_outlined, 'iconColor': const Color(0xFF3B82F6)}; // blue
    } else if (name.contains('food') || name.contains('dining')) {
      return {'icon': Icons.restaurant_outlined, 'iconColor': const Color(0xFFF59E0B)}; // orange
    } else if (name.contains('transport')) {
      return {'icon': Icons.directions_bus_outlined, 'iconColor': const Color(0xFF8B5CF6)}; // purple
    } else if (name.contains('attraction') || name.contains('activity')) {
      return {'icon': Icons.local_activity_outlined, 'iconColor': const Color(0xFFEC4899)}; // pink
    } else if (name.contains('shopping')) {
      return {'icon': Icons.shopping_bag_outlined, 'iconColor': const Color(0xFF10B981)}; // green
    } else {
      return {'icon': Icons.more_horiz, 'iconColor': const Color(0xFF64748B)}; // grey
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: TextStyle(fontSize: 14, color: darkText, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: darkText.withOpacity(0.7), fontWeight: FontWeight.w500),
        prefixIcon: icon != null ? Icon(icon, color: greenAccent, size: 20) : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: greenAccent),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    IconData? icon,
    Color? iconColor,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    IconData Function(String)? iconBuilder,
    Color Function(String)? colorBuilder,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderLight),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Row(
                children: [
                  Icon(iconBuilder != null ? iconBuilder(item) : icon, size: 20, color: colorBuilder != null ? colorBuilder(item) : iconColor),
                  const SizedBox(width: 12),
                  Text(item, style: TextStyle(fontSize: 14, color: darkText, fontWeight: FontWeight.w500)),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

// Simple Custom Painter for dashed border
class DashedRectPainter extends CustomPainter {
  final Color color;
  DashedRectPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(12)), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

