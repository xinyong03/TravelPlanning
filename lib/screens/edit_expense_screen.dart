import 'package:flutter/material.dart';

class EditExpenseScreen extends StatefulWidget {
  const EditExpenseScreen({super.key});

  @override
  State<EditExpenseScreen> createState() => _EditExpenseScreenState();
}

class _EditExpenseScreenState extends State<EditExpenseScreen> {
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color greenAccent = const Color(0xFF10B981);
  final Color borderLight = const Color(0xFFE2E8F0);

  final TextEditingController _expenseNameController = TextEditingController(text: 'Lunch at Myeongdong');
  final TextEditingController _amountController = TextEditingController(text: '45.00');
  final TextEditingController _dateTimeController = TextEditingController(text: '20 Jun 2025, 01:15 PM');
  final TextEditingController _notesController = TextEditingController(text: 'Korean street food lunch');

  String _category = 'Food & Dining';
  String _paymentMethod = 'Cash';
  String _trip = 'Seoul Trip';
  String _day = 'Day 1 (20 Jun 2025)';

  @override
  void dispose() {
    _expenseNameController.dispose();
    _amountController.dispose();
    _dateTimeController.dispose();
    _notesController.dispose();
    super.dispose();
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
          icon: Icon(Icons.arrow_back, color: darkText),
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
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
            onPressed: () {},
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildLabel('Category'),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: borderLight),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _category,
                      isExpanded: true,
                      icon: Icon(Icons.keyboard_arrow_down, color: greyText),
                      items: [_category].map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(4)),
                                child: const Icon(Icons.restaurant_outlined, size: 16, color: Color(0xFFF59E0B)),
                              ),
                              const SizedBox(width: 8),
                              Text(value, style: TextStyle(fontSize: 14, color: darkText)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (_) {},
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                _buildLabel('Expense Name'),
                _buildTextField(_expenseNameController),
                const SizedBox(height: 16),
                
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Amount (RM)'),
                          _buildTextField(_amountController),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Date & Time'),
                          _buildTextField(_dateTimeController, prefixIcon: Icons.calendar_today, prefixColor: greenAccent),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildLabel('Payment Method'),
                _buildDropdown(_paymentMethod, Icons.credit_card_outlined),
                const SizedBox(height: 16),
                
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Trip'),
                          _buildDropdown(_trip, null),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Day'),
                          _buildDropdown(_day, null),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildLabel('Notes (Optional)'),
                _buildTextField(_notesController, maxLines: 3),
                const SizedBox(height: 16),

                _buildLabel('Receipt (Optional)'),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: borderLight),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          'https://images.unsplash.com/photo-1580651315530-69c8e0026377?q=80&w=200&auto=format&fit=crop',
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('receipt_001.jpg', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: darkText)),
                            const SizedBox(height: 4),
                            Text('120 KB', style: TextStyle(fontSize: 11, color: greyText)),
                          ],
                        ),
                      ),
                      Icon(Icons.close, size: 20, color: darkText),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid), // In a real app this would be dotted
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.upload_file_outlined, size: 18, color: darkText),
                          const SizedBox(width: 8),
                          Text('Change Receipt', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: darkText)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('JPG, PNG up to 5MB', style: TextStyle(fontSize: 11, color: greyText)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: greenAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: darkText,
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, {IconData? prefixIcon, Color? prefixColor, int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(fontSize: 14, color: darkText),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderLight)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderLight)),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 18, color: prefixColor ?? greyText) : null,
      ),
    );
  }

  Widget _buildDropdown(String value, IconData? icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: borderLight),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down, color: greyText),
          items: [value].map((String val) {
            return DropdownMenuItem<String>(
              value: val,
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: greyText),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      val,
                      style: TextStyle(fontSize: 14, color: darkText),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (_) {},
        ),
      ),
    );
  }
}
