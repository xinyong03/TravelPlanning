import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'expense_tracking_screen.dart';
import 'add_expense_screen.dart';
import 'budget_comparison_screen.dart';
import 'budget_alerts_screen.dart';
import 'edit_budget_screen.dart';
import '../services/supabase_service.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BudgetScreen extends StatefulWidget {
  final String? tripId; // Optional: pass the active trip's ID
  const BudgetScreen({super.key, this.tripId});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  String _selectedTrip = 'Loading...';
  String _selectedDates = '...';
  String _trendFilter = 'By Day';

  bool _isLoadingTrips = true;
  List<Map<String, dynamic>> _trips = [];
  Map<String, dynamic>? _selectedTripData;

  // Parsed Budget State
  Map<String, dynamic>? _parsedBudget;
  double _totalBudgetNum = 0;
  double _balanceNum = 0;
  double _spentNum = 0;
  List<Map<String, dynamic>> _parsedCategories = [];
  List<Map<String, dynamic>> _actualExpenses = [];

  // Theme colors
  final Color greenAccent = const Color(0xFF10B981);
  final Color blueAccent = const Color(0xFF3B82F6);
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color borderLight = const Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    try {
      final trips = await SupabaseService.getTrips();
      if (trips.isNotEmpty) {
        final now = DateTime.now();
        final upcomingTrips = trips.where((t) {
          if (t['start_date'] == null) return false;
          try {
            final date = DateTime.parse(t['start_date']);
            return date.isAfter(now.subtract(const Duration(days: 1)));
          } catch (_) {
            return false;
          }
        }).toList();

        setState(() {
          _trips = trips;
          if (upcomingTrips.isNotEmpty) {
            // Sort to find the nearest upcoming trip
            upcomingTrips.sort((a, b) => DateTime.parse(a['start_date']).compareTo(DateTime.parse(b['start_date'])));
            _selectedTripData = upcomingTrips.first;
            _selectedTrip = _selectedTripData!['title'];
            _updateDatesFromTrip(_selectedTripData!);
          } else {
            // If no future trips, default to the most recently created trip
            _trips.sort((a, b) => DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at'])));
            _selectedTripData = _trips.first;
            _selectedTrip = _selectedTripData!['title'];
            _updateDatesFromTrip(_selectedTripData!);
          }
        });
        
        await _updateBudgetData(_selectedTripData);
      } else {
        setState(() => _isLoadingTrips = false);
      }
    } catch (e) {
      print('Error loading trips: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTrips = false;
        });
      }
    }
  }

  Future<void> _updateBudgetData(Map<String, dynamic>? trip) async {
    if (trip == null) {
      if (mounted) {
        setState(() {
          _parsedBudget = null;
          _parsedCategories = [];
          _totalBudgetNum = 0;
          _spentNum = 0;
          _balanceNum = 0;
        });
      }
      return;
    }

    try {
      // 1. Fetch Actual Expenses
      final tripId = trip['id'].toString();
      final expenses = await SupabaseService.getExpenses(tripId);
      double actualSpent = 0.0;
      for (final exp in expenses) {
        final amtStr = exp['amount']?.toString() ?? '0';
        actualSpent += double.tryParse(amtStr) ?? 0.0;
      }

      // 2. Parse AI Itinerary for Estimated Budget
      double estimatedTotal = 0.0;
      Map<String, dynamic>? parsedBudget;
      List<Map<String, dynamic>> parsedCategories = [];

      final aiItineraryStr = trip['ai_itinerary'];
      if (aiItineraryStr != null && aiItineraryStr.toString().trim().isNotEmpty) {
        String cleanJson = aiItineraryStr.toString().trim();
        if (cleanJson.startsWith('```')) {
          cleanJson = cleanJson.replaceAll(RegExp(r'^```(json)?\n?', multiLine: true), '');
          cleanJson = cleanJson.replaceAll(RegExp(r'\n?```$'), '');
        }

        try {
          dynamic data = jsonDecode(cleanJson);
          if (data is List && data.isNotEmpty && data.first is Map) {
            data = data.first;
          }

          final tripDetails = data['trip_details'] as Map<String, dynamic>?;
          final budgetBreakdown = (tripDetails != null && tripDetails.containsKey('budget_breakdown'))
              ? tripDetails['budget_breakdown']
              : data['budget_breakdown'];

          if (budgetBreakdown != null) {
            String totalStr = budgetBreakdown['total_budget']?.toString() ?? '0';
            estimatedTotal = _parseCurrencyAmount(totalStr);

            final categoriesMap = budgetBreakdown['categories'] as Map<String, dynamic>? ?? {};
            categoriesMap.forEach((key, value) {
              parsedCategories.add({
                'name': key,
                'amount': value['amount']?.toString() ?? 'RM 0',
                'percentage': value['percentage'] ?? 0,
              });
            });

            parsedCategories.sort((a, b) => (b['percentage'] as num).compareTo(a['percentage'] as num));
            parsedBudget = budgetBreakdown;
          }
        } catch (e) {
          print('Error decoding AI itinerary JSON: $e');
        }
      }

      // 2.5 Override with Custom Budget if available
      final customBudget = await SupabaseService.getBudget(tripId);
      if (customBudget != null && customBudget > 0) {
        estimatedTotal = customBudget;
      }

      // 3. Calculate Remaining
      double remaining = estimatedTotal - actualSpent;

      if (mounted) {
        setState(() {
          _totalBudgetNum = estimatedTotal;
          _spentNum = actualSpent;
          _balanceNum = remaining;
          _parsedBudget = parsedBudget;
          _parsedCategories = parsedCategories;
          _actualExpenses = expenses;
        });
      }
    } catch (e) {
      print('Error parsing budget data: $e');
      if (mounted) {
        setState(() {
          _parsedBudget = null;
          _parsedCategories = [];
          _totalBudgetNum = 0;
          _spentNum = 0;
          _balanceNum = 0;
          _actualExpenses = [];
        });
      }
    }
  }

  Future<void> _checkBudgetAlerts() async {
    if (_totalBudgetNum <= 0) return;

    final prefs = await SharedPreferences.getInstance();
    final notify80Percent = prefs.getBool('notify_80_percent') ?? true;
    final notifyExceeded = prefs.getBool('notify_exceeded') ?? true;

    double percentUsed = _spentNum / _totalBudgetNum;

    if (notifyExceeded && percentUsed > 1.0) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: Colors.red),
              const SizedBox(width: 8),
              Text('Budget Exceeded!', style: TextStyle(color: Colors.red)),
            ],
          ),
          content: Text('You have spent RM ${_spentNum.toStringAsFixed(0)} which is over your RM ${_totalBudgetNum.toStringAsFixed(0)} budget.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      );
    } else if (notify80Percent && percentUsed >= 0.8) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              const SizedBox(width: 8),
              Text('Budget Alert', style: TextStyle(color: Colors.orange)),
            ],
          ),
          content: Text('You have used ${(percentUsed * 100).toStringAsFixed(0)}% of your overall budget (RM ${_spentNum.toStringAsFixed(0)} of RM ${_totalBudgetNum.toStringAsFixed(0)}).'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      );
    }
  }

  double _parseCurrencyAmount(String amountStr) {
    final cleanStr = amountStr.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleanStr) ?? 0;
  }

  void _updateDatesFromTrip(Map<String, dynamic> trip) {
    try {
      if (trip['start_date'] != null && trip['end_date'] != null) {
        final start = DateTime.parse(trip['start_date']);
        final end = DateTime.parse(trip['end_date']);
        final formatter = DateFormat('d MMM yyyy');
        final days = end.difference(start).inDays + 1;
        _selectedDates = '${formatter.format(start)} – ${formatter.format(end)} ($days Days)';
      } else {
        _selectedDates = 'Dates not set';
      }
    } catch (_) {
      _selectedDates = 'Dates not set';
    }
  }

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
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    // Dropdowns
                    _isLoadingTrips 
                        ? const Center(child: CircularProgressIndicator())
                        : _buildTripSearchField(),
                    const SizedBox(height: 12),
                    _buildTopDropdown(Icons.calendar_today_outlined, _selectedDates, [_selectedDates]),
                    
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

  Widget _buildTripSearchField() {
    return Autocomplete<Map<String, dynamic>>(
      key: ValueKey(_selectedTripData?['id']),
      initialValue: TextEditingValue(text: _selectedTrip),
      displayStringForOption: (option) => option['title'] ?? '',
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text.isEmpty) {
          return _trips;
        }
        return _trips.where((trip) {
          final title = trip['title']?.toString().toLowerCase() ?? '';
          return title.contains(textEditingValue.text.toLowerCase());
        });
      },
      onSelected: (Map<String, dynamic> selection) async {
        setState(() {
          _selectedTripData = selection;
          _selectedTrip = selection['title'] ?? '';
          _updateDatesFromTrip(selection);
        });
        await _updateBudgetData(selection);
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.work_outline, size: 20, color: Color(0xFF64748B)),
            hintText: 'Search trips...',
            hintStyle: TextStyle(fontSize: 14, color: greyText),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: greenAccent),
            ),
          ),
          style: TextStyle(fontSize: 14, color: darkText, fontWeight: FontWeight.w500),
        );
      },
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

  Map<String, dynamic> _getCategoryStyle(String name) {
    name = name.toLowerCase();
    if (name.contains('accommodation') || name.contains('hotel')) {
      return {'icon': Icons.hotel_outlined, 'bgColor': const Color(0xFFEFF6FF), 'iconColor': const Color(0xFF3B82F6)};
    } else if (name.contains('food') || name.contains('dining') || name.contains('meal')) {
      return {'icon': Icons.restaurant_outlined, 'bgColor': const Color(0xFFFEF3C7), 'iconColor': const Color(0xFFF59E0B)};
    } else if (name.contains('transport') || name.contains('flight') || name.contains('travel')) {
      return {'icon': Icons.directions_transit_outlined, 'bgColor': const Color(0xFFF5F3FF), 'iconColor': const Color(0xFF8B5CF6)};
    } else if (name.contains('attraction') || name.contains('activity') || name.contains('tour')) {
      return {'icon': Icons.confirmation_num_outlined, 'bgColor': const Color(0xFFFFFBEB), 'iconColor': const Color(0xFFFBBF24)};
    } else if (name.contains('shopping')) {
      return {'icon': Icons.shopping_bag_outlined, 'bgColor': const Color(0xFFFEF2F2), 'iconColor': const Color(0xFFEF4444)};
    } else {
      return {'icon': Icons.more_horiz, 'bgColor': const Color(0xFFF8FAFC), 'iconColor': const Color(0xFF94A3B8)};
    }
  }

  Widget _buildOverallBudgetCard() {
    final currencyFormat = NumberFormat('#,##0', 'en_US');
    final totalBudgetStr = 'RM ${currencyFormat.format(_totalBudgetNum)}';
    final spentStr = 'RM ${currencyFormat.format(_spentNum)}';
    final balanceStr = 'RM ${currencyFormat.format(_balanceNum)}';
    final double percentage = _totalBudgetNum > 0 ? _spentNum / _totalBudgetNum : 0;
    final int percentageInt = (percentage * 100).round();

    final List<Color> chartColors = [
      greenAccent,
      const Color(0xFFF59E0B), // Orange
      const Color(0xFF8B5CF6), // Purple
      const Color(0xFFFBBF24), // Yellow
      const Color(0xFF3B82F6), // Blue
      const Color(0xFFEF4444), // Red
      const Color(0xFFCBD5E1), // Grey
    ];
    
    List<PieChartSectionData> pieSections;
    if (_parsedCategories.isEmpty || _totalBudgetNum == 0) {
       pieSections = [PieChartSectionData(color: const Color(0xFFE2E8F0), value: 100, title: '', radius: 12)];
    } else {
       pieSections = List.generate(_parsedCategories.length, (i) {
         final num pct = _parsedCategories[i]['percentage'] ?? 0;
         return PieChartSectionData(
           color: chartColors[i % chartColors.length], 
           value: pct.toDouble(), 
           title: '', 
           radius: 12
         );
       });
    }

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
                  if (_selectedTripData == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a trip first.')));
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => EditBudgetScreen(
                      tripData: _selectedTripData,
                      totalBudget: _totalBudgetNum,
                      parsedBudget: _parsedBudget,
                      parsedCategories: _parsedCategories,
                    )),
                  ).then((_) async {
                    await _updateBudgetData(_selectedTripData);
                    _checkBudgetAlerts();
                  });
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
                        sections: pieSections,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Total Budget', style: TextStyle(fontSize: 10, color: greyText)),
                        const SizedBox(height: 4),
                        Text(
                          totalBudgetStr,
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
                    Text(spentStr, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: greenAccent)),
                    const SizedBox(height: 16),
                    Text('Remaining', style: TextStyle(fontSize: 12, color: greyText)),
                    const SizedBox(height: 4),
                    Text(balanceStr, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: blueAccent)),
                    const SizedBox(height: 16),
                    Text('$percentageInt% of budget used', style: TextStyle(fontSize: 11, color: greyText)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: percentage,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)), // green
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
              children: _parsedCategories.isEmpty 
                  ? [const Center(child: Text('No budget breakdown available', style: TextStyle(color: Colors.grey)))] 
                  : _parsedCategories.map((cat) {
                      final style = _getCategoryStyle(cat['name']);
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: _buildCategoryPill(style['icon'], style['bgColor'], style['iconColor'], cat['name'], cat['amount'], '${cat['percentage']}%'),
                      );
                    }).toList(),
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
    final bool isCategory = _trendFilter == 'By Category';

    // Process actual expenses for the chart
    final Map<String, double> aggregatedTotals = {};
    for (final exp in _actualExpenses) {
      if (isCategory) {
        final cat = exp['category']?.toString() ?? 'Other';
        final amt = double.tryParse(exp['amount']?.toString() ?? '0') ?? 0;
        aggregatedTotals[cat] = (aggregatedTotals[cat] ?? 0) + amt;
      } else {
        final dateStr = exp['expense_date']?.toString().split('T')[0] ?? '';
        if (dateStr.isNotEmpty) {
          final amt = double.tryParse(exp['amount']?.toString() ?? '0') ?? 0;
          aggregatedTotals[dateStr] = (aggregatedTotals[dateStr] ?? 0) + amt;
        }
      }
    }

    final sortedKeys = aggregatedTotals.keys.toList();
    if (!isCategory) {
      sortedKeys.sort();
    } else {
      // Sort categories by amount descending
      sortedKeys.sort((a, b) => aggregatedTotals[b]!.compareTo(aggregatedTotals[a]!));
    }
    
    List<FlSpot> spots = [];
    double maxY = 0;
    
    if (sortedKeys.isEmpty) {
      spots = [const FlSpot(1, 0), const FlSpot(5, 0)];
      maxY = 100;
    } else {
      for (int i = 0; i < sortedKeys.length; i++) {
        final total = aggregatedTotals[sortedKeys[i]]!;
        if (total > maxY) maxY = total;
        spots.add(FlSpot((i + 1).toDouble(), total));
      }
      maxY = (maxY * 1.2).ceilToDouble(); // Add some padding
      if (maxY < 100) maxY = 100;
      
      // Pad graph to look good if only 1 day/category is present
      if (spots.length == 1) {
         spots.add(FlSpot(2, spots[0].y));
      }
    }

    final maxX = spots.length > 1 ? spots.length.toDouble() : 5.0;
    double yInterval = maxY / 4;
    if (yInterval == 0) yInterval = 100;
    yInterval = (yInterval / 10).ceil() * 10;
    if (yInterval > 100) yInterval = (yInterval / 100).ceil() * 100;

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
                  horizontalInterval: yInterval,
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
                        final index = value.toInt() - 1;
                        if (index >= 0 && index < sortedKeys.length) {
                          if (isCategory) {
                            String label = sortedKeys[index];
                            if (label.length > 8) label = '${label.substring(0, 6)}..';
                            return Padding(
                              padding: const EdgeInsets.only(top: 8), 
                              child: Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 10))
                            );
                          } else {
                            final dateStr = sortedKeys[index];
                            final parsedDate = DateTime.tryParse(dateStr);
                            final displayStr = parsedDate != null ? DateFormat('d MMM').format(parsedDate) : 'Day ${index + 1}';
                            return Padding(
                              padding: const EdgeInsets.only(top: 8), 
                              child: Text(displayStr, style: const TextStyle(color: Color(0xFF64748B), fontSize: 10))
                            );
                          }
                        } else if (sortedKeys.isEmpty) {
                           return const Padding(padding: EdgeInsets.only(top: 8), child: Text('-', style: TextStyle(color: Color(0xFF64748B), fontSize: 10)));
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: yInterval,
                      reservedSize: 35,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value >= 1000 ? 'RM\n${(value/1000).toStringAsFixed(1)}k' : value.toInt().toString(),
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
                          textAlign: TextAlign.left,
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 1,
                maxX: maxX,
                minY: 0,
                maxY: maxY,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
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
              if (_selectedTripData == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a trip first.')));
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AddExpenseScreen(
                  tripId: _selectedTripData!['id'],
                )),
              ).then((value) async {
                if (value == true) {
                  await _updateBudgetData(_selectedTripData);
                  _checkBudgetAlerts();
                }
              });
            }),
            _buildActionItem(Icons.list_alt, 'Expense\nTracking', onTap: () {
              if (_selectedTripData == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a trip first.')));
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ExpenseTrackingScreen(
                  tripId: _selectedTripData!['id'],
                )),
              ).then((_) async {
                await _updateBudgetData(_selectedTripData);
                _checkBudgetAlerts();
              });
            }),
            _buildActionItem(Icons.bar_chart, 'Budget\nComparison', onTap: () {
              if (_selectedTripData == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a trip first.')));
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => BudgetComparisonScreen(
                  tripId: _selectedTripData!['id'],
                )),
              );
            }),
            _buildActionItem(Icons.notifications_active_outlined, 'Budget\nAlerts', onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const BudgetAlertsScreen()),
              );
            }),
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
