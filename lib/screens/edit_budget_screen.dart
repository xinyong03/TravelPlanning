import 'package:flutter/material.dart';

class EditBudgetScreen extends StatefulWidget {
  final Map<String, dynamic>? tripData;
  final double totalBudget;
  final Map<String, dynamic>? parsedBudget;
  final List<Map<String, dynamic>> parsedCategories;

  const EditBudgetScreen({
    super.key,
    this.tripData,
    this.totalBudget = 0,
    this.parsedBudget,
    this.parsedCategories = const [],
  });

  @override
  State<EditBudgetScreen> createState() => _EditBudgetScreenState();
}

class _EditBudgetScreenState extends State<EditBudgetScreen> {
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color greenAccent = const Color(0xFF10B981);
  final Color borderLight = const Color(0xFFE2E8F0);

  late TextEditingController _tripNameController;
  late TextEditingController _datesController;
  late TextEditingController _totalBudgetController;
  
  String _currency = 'MYR (RM)';

  @override
  void initState() {
    super.initState();
    String tName = widget.tripData?['destination'] ?? 'Unknown Trip';
    String datesStr = _formatDates(widget.tripData);
    
    _tripNameController = TextEditingController(text: tName);
    _datesController = TextEditingController(text: datesStr);
    _totalBudgetController = TextEditingController(text: 'RM ${widget.totalBudget.toStringAsFixed(0)}');
  }

  String _formatDates(Map<String, dynamic>? trip) {
    if (trip == null) return '';
    try {
      if (trip['start_date'] != null && trip['end_date'] != null) {
        DateTime start = DateTime.parse(trip['start_date']);
        DateTime end = DateTime.parse(trip['end_date']);
        int days = end.difference(start).inDays + 1;
        String startStr = _formatDateStr(start);
        String endStr = '${end.day} ${_monthName(end.month)} ${end.year}';
        return '$startStr - $endStr ($days Days)';
      }
    } catch (_) {}
    return '';
  }
  
  String _formatDateStr(DateTime date) {
    return '${date.day} ${_monthName(date.month)}';
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  Map<String, dynamic> _getCategoryStyle(String name) {
    name = name.toLowerCase();
    if (name.contains('accommodation') || name.contains('hotel')) {
      return {'icon': Icons.hotel_outlined, 'iconColor': const Color(0xFF3B82F6), 'iconBg': const Color(0xFFEFF6FF)};
    } else if (name.contains('food') || name.contains('dining')) {
      return {'icon': Icons.restaurant_outlined, 'iconColor': const Color(0xFFF59E0B), 'iconBg': const Color(0xFFFFF7ED)};
    } else if (name.contains('transport')) {
      return {'icon': Icons.directions_bus_outlined, 'iconColor': const Color(0xFF8B5CF6), 'iconBg': const Color(0xFFF3E8FF)};
    } else if (name.contains('attraction') || name.contains('activity')) {
      return {'icon': Icons.local_activity_outlined, 'iconColor': const Color(0xFFEC4899), 'iconBg': const Color(0xFFFAF5FF)};
    } else if (name.contains('shopping')) {
      return {'icon': Icons.shopping_bag_outlined, 'iconColor': greenAccent, 'iconBg': const Color(0xFFECFDF5)};
    } else {
      return {'icon': Icons.more_horiz, 'iconColor': const Color(0xFF64748B), 'iconBg': const Color(0xFFF1F5F9)};
    }
  }

  @override
  void dispose() {
    _tripNameController.dispose();
    _datesController.dispose();
    _totalBudgetController.dispose();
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
          'Edit Budget',
          style: TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCard(
                  title: 'Trip Information',
                  icon: Icons.flight_takeoff,
                  child: Column(
                    children: [
                      _buildTextField('Trip Name', _tripNameController),
                      const SizedBox(height: 16),
                      _buildTextField('Travel Dates', _datesController, suffixIcon: Icons.calendar_today, suffixColor: greenAccent),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _buildCard(
                  title: 'Total Budget',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('Currency', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: darkText))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: borderLight),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Text(_currency, style: TextStyle(fontSize: 13, color: darkText)),
                                const SizedBox(width: 8),
                                Icon(Icons.keyboard_arrow_down, size: 16, color: greyText),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Total Budget Amount', style: TextStyle(fontSize: 12, color: greyText)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _totalBudgetController,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: darkText),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderLight)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderLight)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('This is the total budget for your trip.', style: TextStyle(fontSize: 11, color: greyText)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _buildCard(
                  title: 'Budget Breakdown',
                  child: Column(
                    children: [
                      if (widget.parsedCategories.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No categories available.', style: TextStyle(color: Colors.grey)),
                        ),
                      ...widget.parsedCategories.map((cat) {
                        final style = _getCategoryStyle(cat['name']);
                        return _buildBreakdownRow(
                          style['icon'],
                          style['iconBg'],
                          style['iconColor'],
                          cat['name'],
                          '${cat['percentage']}%',
                          cat['amount'].toString(),
                        );
                      }).toList(),
                      const Divider(height: 32, color: Color(0xFFF1F5F9)),
                      Row(
                        children: [
                          Expanded(child: Text('Total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkText))),
                          SizedBox(width: 50, child: Text('100%', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: greyText))),
                          SizedBox(width: 80, child: Text('RM ${widget.totalBudget.toStringAsFixed(0)}', textAlign: TextAlign.right, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: greenAccent))),
                        ],
                      ),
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
              child: Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: borderLight, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Reset', style: TextStyle(color: darkText, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: greenAccent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text('Save Budget', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, IconData? icon, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderLight, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: greenAccent),
                const SizedBox(width: 8),
              ],
              Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: darkText)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {IconData? suffixIcon, Color? suffixColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: greyText)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: TextStyle(fontSize: 14, color: darkText),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderLight)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderLight)),
            suffixIcon: suffixIcon != null ? Icon(suffixIcon, size: 20, color: suffixColor ?? greyText) : null,
          ),
        ),
      ],
    );
  }

  Widget _buildBreakdownRow(IconData icon, Color iconBg, Color iconColor, String label, String percent, String amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: darkText))),
          SizedBox(width: 40, child: Text(percent, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: greyText))),
          Container(
            width: 80,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(border: Border.all(color: borderLight), borderRadius: BorderRadius.circular(8)),
            child: Text(amount, style: TextStyle(fontSize: 13, color: darkText)),
          ),
        ],
      ),
    );
  }
}
