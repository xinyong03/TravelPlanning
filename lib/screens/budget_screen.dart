import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'expense_tracking_screen.dart';
import 'add_expense_screen.dart';
import 'budget_comparison_screen.dart';
import 'edit_budget_screen.dart';

class BudgetScreen extends StatefulWidget {
  final String? tripId; // Optional: pass the active trip's ID
  const BudgetScreen({super.key, this.tripId});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  String _selectedTrip = 'Seoul Trip';
  String _selectedDates = '20 Jun – 24 Jun 2025 (5 Days)';
  String _trendFilter = 'By Day';

  // Theme colors
  final Color greenAccent = const Color(0xFF10B981);
  final Color blueAccent = const Color(0xFF3B82F6);
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color borderLight = const Color(0xFFF1F5F9);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              backgroundColor: const Color(0xFFFAFAFA),
              elevation: 0,
              pinned: true,
              centerTitle: true,
              title: Text(
                'Budget Overview',
                style: TextStyle(
                  color: darkText,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.notifications_none_outlined, color: Color(0xFF334155)),
                  onPressed: () {},
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    // Dropdowns
                    _buildTopDropdown(Icons.work_outline, _selectedTrip, ['Seoul Trip', 'Tokyo Trip']),
                    const SizedBox(height: 12),
                    _buildTopDropdown(Icons.calendar_today_outlined, _selectedDates, ['20 Jun – 24 Jun 2025 (5 Days)']),
                    
                    const SizedBox(height: 24),
                    
                    // Overall Budget Card
                    _buildOverallBudgetCard(),
                    
                    const SizedBox(height: 24),
                    
                    // Spending Trend Card
                    _buildSpendingTrendCard(),
                    
                    const SizedBox(height: 24),
                    
                    // Quick Actions
                    _buildQuickActionsRow(),
                    
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopDropdown(IconData icon, String value, List<String> items) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderLight, width: 1.5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8)),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Row(
                children: [
                  Icon(icon, size: 20, color: const Color(0xFF64748B)),
                  const SizedBox(width: 12),
                  Text(
                    item,
                    style: TextStyle(fontSize: 14, color: darkText, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null && items.length > 1) {
              setState(() => _selectedTrip = val);
            }
          },
        ),
      ),
    );
  }

  Widget _buildOverallBudgetCard() {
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
          // Card Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Overall Budget',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const EditBudgetScreen()),
                  );
                },
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 14, color: greenAccent),
                    const SizedBox(width: 4),
                    Text(
                      'Edit Budget',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: greenAccent),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Chart and Summary
          Row(
            children: [
              // Donut Chart
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 0,
                        centerSpaceRadius: 55,
                        startDegreeOffset: -90,
                        sections: [
                          PieChartSectionData(color: greenAccent, value: 39, title: '', radius: 12),
                          PieChartSectionData(color: const Color(0xFFF59E0B), value: 26, title: '', radius: 12), // Orange
                          PieChartSectionData(color: const Color(0xFF8B5CF6), value: 18, title: '', radius: 12), // Purple
                          PieChartSectionData(color: const Color(0xFFFBBF24), value: 10, title: '', radius: 12), // Yellow
                          PieChartSectionData(color: const Color(0xFFCBD5E1), value: 7, title: '', radius: 12), // Grey
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Total Budget', style: TextStyle(fontSize: 10, color: greyText)),
                        const SizedBox(height: 4),
                        Text(
                          'RM 4,280',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkText),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              // Right side breakdown
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Spent', style: TextStyle(fontSize: 12, color: greyText)),
                    const SizedBox(height: 4),
                    Text('RM 2,650', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: greenAccent)),
                    const SizedBox(height: 16),
                    Text('Remaining', style: TextStyle(fontSize: 12, color: greyText)),
                    const SizedBox(height: 4),
                    Text('RM 1,630', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: blueAccent)),
                    const SizedBox(height: 16),
                    Text('62% of budget used', style: TextStyle(fontSize: 11, color: greyText)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: const LinearProgressIndicator(
                        value: 0.62,
                        minHeight: 8,
                        backgroundColor: Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF10B981)), // green
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Categories Scroll Row
          SizedBox(
            height: 135, // Increased height to prevent overflow
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildCategoryPill(Icons.hotel_outlined, const Color(0xFFEFF6FF), const Color(0xFF3B82F6), 'Accommodation', 'RM 1,680', '39%'),
                const SizedBox(width: 12),
                _buildCategoryPill(Icons.restaurant_outlined, const Color(0xFFFEF3C7), const Color(0xFFF59E0B), 'Food & Dining', 'RM 1,120', '26%'),
                const SizedBox(width: 12),
                _buildCategoryPill(Icons.directions_transit_outlined, const Color(0xFFF5F3FF), const Color(0xFF8B5CF6), 'Transport', 'RM 780', '18%'),
                const SizedBox(width: 12),
                _buildCategoryPill(Icons.confirmation_num_outlined, const Color(0xFFFFFBEB), const Color(0xFFFBBF24), 'Attractions', 'RM 420', '10%'),
                const SizedBox(width: 12),
                _buildCategoryPill(Icons.more_horiz, const Color(0xFFF8FAFC), const Color(0xFF94A3B8), 'Others', 'RM 280', '7%'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPill(IconData icon, Color bgColor, Color iconColor, String title, String amount, String percentage) {
    return Container(
      width: 95,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderLight, width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(fontSize: 9, color: darkText, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(amount, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: darkText)),
          const SizedBox(height: 4),
          Text(percentage, style: TextStyle(fontSize: 10, color: greyText, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildSpendingTrendCard() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Spending Trend',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: borderLight, width: 1.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _trendFilter,
                    icon: const Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFF10B981)),
                    isDense: true,
                    style: TextStyle(fontSize: 12, color: greenAccent, fontWeight: FontWeight.w600),
                    items: ['By Day', 'By Category'].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _trendFilter = val);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Line Chart
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 300,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(color: borderLight, strokeWidth: 1);
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        const style = TextStyle(color: Color(0xFF64748B), fontSize: 10);
                        switch (value.toInt()) {
                          case 1: return const Padding(padding: EdgeInsets.only(top: 8), child: Text('Day 1', style: style));
                          case 2: return const Padding(padding: EdgeInsets.only(top: 8), child: Text('Day 2', style: style));
                          case 3: return const Padding(padding: EdgeInsets.only(top: 8), child: Text('Day 3', style: style));
                          case 4: return const Padding(padding: EdgeInsets.only(top: 8), child: Text('Day 4', style: style));
                          case 5: return const Padding(padding: EdgeInsets.only(top: 8), child: Text('Day 5', style: style));
                          default: return const Text('');
                        }
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 300,
                      reservedSize: 35,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value == 1200 ? 'RM\n1,200' : value.toInt().toString(),
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
                          textAlign: TextAlign.left,
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 1,
                maxX: 5,
                minY: 0,
                maxY: 1200,
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                      FlSpot(1, 250),
                      FlSpot(2, 680),
                      FlSpot(3, 1000),
                      FlSpot(4, 600),
                      FlSpot(5, 1100),
                    ],
                    isCurved: false, // In the design, it's straight lines connected
                    color: greenAccent,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: Colors.white,
                          strokeWidth: 2,
                          strokeColor: greenAccent,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          greenAccent.withOpacity(0.2),
                          greenAccent.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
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

  Widget _buildQuickActionsRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: darkText,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildActionItem(Icons.add, 'Add Expense', isAdd: true, onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AddExpenseScreen(
                  tripId: widget.tripId ?? 'default',
                )),
              );
            }),
            _buildActionItem(Icons.list_alt, 'Expense\nTracking', onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ExpenseTrackingScreen(
                  tripId: widget.tripId ?? 'default',
                )),
              );
            }),
            _buildActionItem(Icons.bar_chart, 'Budget\nComparison', onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const BudgetComparisonScreen()),
              );
            }),
            _buildActionItem(Icons.notifications_active_outlined, 'Budget\nAlerts'),
          ],
        ),
      ],
    );
  }

  Widget _buildActionItem(IconData icon, String label, {bool isAdd = false, VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderLight, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.01),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: isAdd ? Border.all(color: greenAccent, width: 1.5) : null,
              ),
              child: Icon(icon, color: isAdd ? greenAccent : darkText, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: darkText,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
