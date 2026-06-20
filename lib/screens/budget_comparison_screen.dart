import 'package:flutter/material.dart';

class BudgetComparisonScreen extends StatelessWidget {
  const BudgetComparisonScreen({super.key});

  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color greenAccent = const Color(0xFF10B981);
  final Color lightGreen = const Color(0xFFD1FAE5);
  final Color borderLight = const Color(0xFFF1F5F9);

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
          'Budget Comparison',
          style: TextStyle(
            color: darkText,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTotalComparisonCard(),
            const SizedBox(height: 20),
            _buildCategoryComparisonCard(),
            const SizedBox(height: 20),
            _buildStatusBanner(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalComparisonCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderLight, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Comparison',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Estimated Budget', style: TextStyle(fontSize: 11, color: greyText)),
                  const SizedBox(height: 4),
                  Text('RM 4,280', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: darkText)),
                ],
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 70,
                    height: 70,
                    child: CircularProgressIndicator(
                      value: 0.62,
                      strokeWidth: 6,
                      backgroundColor: borderLight,
                      valueColor: AlwaysStoppedAnimation<Color>(greenAccent),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('62%', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkText)),
                      Text('used', style: TextStyle(fontSize: 10, color: greyText)),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Actual Spent', style: TextStyle(fontSize: 11, color: greyText)),
                  const SizedBox(height: 4),
                  Text('RM 2,650', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: darkText)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Text('Remaining', style: TextStyle(fontSize: 12, color: greyText)),
                const SizedBox(height: 4),
                Text('RM 1,630', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: const Color(0xFF2563EB))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryComparisonCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderLight, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Category Comparison',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              Row(
                children: [
                  Container(width: 12, height: 6, decoration: BoxDecoration(color: lightGreen, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 4),
                  Text('Estimated', style: TextStyle(fontSize: 10, color: greyText)),
                  const SizedBox(width: 12),
                  Container(width: 12, height: 6, decoration: BoxDecoration(color: greenAccent, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 4),
                  Text('Actual', style: TextStyle(fontSize: 10, color: greyText)),
                ],
              )
            ],
          ),
          const SizedBox(height: 24),
          _buildCategoryRow(
            icon: Icons.hotel_outlined,
            iconBg: const Color(0xFFF1F5F9),
            iconColor: const Color(0xFF3B82F6),
            title: 'Accommodation',
            estText: 'RM 1,680',
            actText: 'RM 1,450',
            diffText: '-RM 230',
            diffColor: greenAccent,
            estPercent: 1.0,
            actPercent: 0.86,
          ),
          const SizedBox(height: 20),
          _buildCategoryRow(
            icon: Icons.restaurant_outlined,
            iconBg: const Color(0xFFFFF7ED),
            iconColor: const Color(0xFFF59E0B),
            title: 'Food & Dining',
            estText: 'RM 1,120',
            actText: 'RM 895',
            diffText: '-RM 225',
            diffColor: greenAccent,
            estPercent: 0.7,
            actPercent: 0.55,
          ),
          const SizedBox(height: 20),
          _buildCategoryRow(
            icon: Icons.directions_transit_outlined,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF2563EB),
            title: 'Transport',
            estText: 'RM 780',
            actText: 'RM 650',
            diffText: '-RM 130',
            diffColor: greenAccent,
            estPercent: 0.5,
            actPercent: 0.4,
          ),
          const SizedBox(height: 20),
          _buildCategoryRow(
            icon: Icons.confirmation_num_outlined,
            iconBg: const Color(0xFFFAF5FF),
            iconColor: const Color(0xFF9333EA),
            title: 'Attractions & Activities',
            estText: 'RM 420',
            actText: 'RM 380',
            diffText: '-RM 40',
            diffColor: greenAccent,
            estPercent: 0.35,
            actPercent: 0.3,
          ),
          const SizedBox(height: 20),
          _buildCategoryRow(
            icon: Icons.shopping_bag_outlined,
            iconBg: const Color(0xFFFEF2F2),
            iconColor: const Color(0xFFEF4444),
            title: 'Shopping',
            estText: 'RM 200',
            actText: 'RM 150',
            diffText: '-RM 50',
            diffColor: greenAccent,
            estPercent: 0.25,
            actPercent: 0.18,
          ),
          const SizedBox(height: 20),
          _buildCategoryRow(
            icon: Icons.more_horiz,
            iconBg: const Color(0xFFF1F5F9),
            iconColor: const Color(0xFF64748B),
            title: 'Others',
            estText: 'RM 80',
            actText: 'RM 125',
            diffText: '+RM 45',
            diffColor: const Color(0xFFEF4444), // Red for over budget
            estPercent: 0.15,
            actPercent: 0.25,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String estText,
    required String actText,
    required String diffText,
    required Color diffColor,
    required double estPercent,
    required double actPercent,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: darkText),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Container(
                          height: 6,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: estPercent,
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: lightGreen,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 50,
                    child: Text(estText, style: TextStyle(fontSize: 9, color: greyText)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Container(
                          height: 6,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: actPercent,
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: greenAccent,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 50,
                    child: Text(actText, style: TextStyle(fontSize: 9, color: greyText)),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          width: 55,
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              diffText,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: diffColor),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: lightGreen.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: lightGreen),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, color: greenAccent, size: 18),
          const SizedBox(width: 8),
          Text(
            'Great! You are within your budget.',
            style: TextStyle(
              color: greenAccent,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
