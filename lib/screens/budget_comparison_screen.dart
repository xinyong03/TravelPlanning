import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/supabase_service.dart';

class BudgetComparisonScreen extends StatefulWidget {
  final String tripId;

  const BudgetComparisonScreen({super.key, required this.tripId});

  @override
  State<BudgetComparisonScreen> createState() => _BudgetComparisonScreenState();
}

class _BudgetComparisonScreenState extends State<BudgetComparisonScreen> {
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color greenAccent = const Color(0xFF10B981);
  final Color lightGreen = const Color(0xFFD1FAE5);
  final Color borderLight = const Color(0xFFF1F5F9);
  final Color redAccent = const Color(0xFFEF4444);
  final Color blueAccent = const Color(0xFF2563EB);

  bool _isLoading = true;

  double _estimatedTotal = 0;
  double _actualTotal = 0;

  Map<String, double> _estimatedCategories = {};
  Map<String, double> _actualCategories = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // 1. Fetch trip and parse estimated budget
      final trips = await SupabaseService.getTrips();
      final trip = trips.firstWhere((t) => t['id'] == widget.tripId, orElse: () => {});
      
      if (trip.isNotEmpty) {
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
              _estimatedTotal = _parseCurrencyAmount(totalStr);

              final categoriesObj = budgetBreakdown['categories'];
              if (categoriesObj is Map<String, dynamic>) {
                categoriesObj.forEach((key, value) {
                  if (value is Map<String, dynamic>) {
                    _estimatedCategories[key] = _parseCurrencyAmount(value['amount']?.toString() ?? '0');
                  }
                });
              }
            }
          } catch (e) {
            print('Error parsing budget JSON in comparison: $e');
          }
        }
      }

      // 2. Fetch expenses and calculate actuals
      final expenses = await SupabaseService.getExpenses(widget.tripId);
      for (final exp in expenses) {
        final amt = double.tryParse(exp['amount']?.toString() ?? '0') ?? 0;
        _actualTotal += amt;
        
        final cat = exp['category']?.toString() ?? 'Others';
        _actualCategories[cat] = (_actualCategories[cat] ?? 0) + amt;
      }

    } catch (e) {
      print('Error loading comparison data: $e');
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  double _parseCurrencyAmount(String amountStr) {
    final cleanStr = amountStr.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleanStr) ?? 0;
  }

  Map<String, dynamic> _getCategoryStyle(String name) {
    name = name.toLowerCase();
    if (name.contains('accommodation') || name.contains('hotel')) {
      return {'icon': Icons.hotel_outlined, 'iconColor': const Color(0xFF3B82F6), 'iconBg': const Color(0xFFF1F5F9)};
    } else if (name.contains('food') || name.contains('dining')) {
      return {'icon': Icons.restaurant_outlined, 'iconColor': const Color(0xFFF59E0B), 'iconBg': const Color(0xFFFFF7ED)};
    } else if (name.contains('transport')) {
      return {'icon': Icons.directions_bus_outlined, 'iconColor': const Color(0xFF8B5CF6), 'iconBg': const Color(0xFFEFF6FF)};
    } else if (name.contains('attraction') || name.contains('activity')) {
      return {'icon': Icons.local_activity_outlined, 'iconColor': const Color(0xFFEC4899), 'iconBg': const Color(0xFFFAF5FF)};
    } else if (name.contains('shopping')) {
      return {'icon': Icons.shopping_bag_outlined, 'iconColor': greenAccent, 'iconBg': const Color(0xFFECFDF5)};
    } else {
      return {'icon': Icons.more_horiz, 'iconColor': const Color(0xFF64748B), 'iconBg': const Color(0xFFF8FAFC)};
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
      body: _isLoading 
        ? Center(child: CircularProgressIndicator(color: greenAccent))
        : SingleChildScrollView(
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
    double percentageUsed = _estimatedTotal > 0 ? _actualTotal / _estimatedTotal : 0;
    if (percentageUsed > 1.0) percentageUsed = 1.0;
    final int percentInt = (percentageUsed * 100).toInt();
    
    double remaining = _estimatedTotal - _actualTotal;
    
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
                  Text('RM ${_estimatedTotal.toStringAsFixed(0)}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: darkText)),
                ],
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 70,
                    height: 70,
                    child: CircularProgressIndicator(
                      value: percentageUsed,
                      strokeWidth: 6,
                      backgroundColor: borderLight,
                      valueColor: AlwaysStoppedAnimation<Color>(percentageUsed > 0.9 ? redAccent : greenAccent),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${percentInt}%', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkText)),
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
                  Text('RM ${_actualTotal.toStringAsFixed(0)}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: darkText)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Text(remaining >= 0 ? 'Remaining' : 'Overspent', style: TextStyle(fontSize: 12, color: greyText)),
                const SizedBox(height: 4),
                Text('RM ${remaining.abs().toStringAsFixed(0)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: remaining >= 0 ? blueAccent : redAccent)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryComparisonCard() {
    // Combine all unique categories from both estimated and actual
    final Set<String> allCategories = {..._estimatedCategories.keys, ..._actualCategories.keys};
    
    // Sort to have standard ones first, pushing 'Others' to the bottom
    final sortedCats = allCategories.toList()..sort((a, b) {
      if (a.toLowerCase() == 'others') return 1;
      if (b.toLowerCase() == 'others') return -1;
      return a.compareTo(b);
    });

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
          
          if (sortedCats.isEmpty)
             const Padding(
               padding: EdgeInsets.all(20),
               child: Text('No category data available.', style: TextStyle(color: Colors.grey)),
             ),

          ...sortedCats.map((cat) {
            final est = _estimatedCategories[cat] ?? 0;
            final act = _actualCategories[cat] ?? 0;
            
            final style = _getCategoryStyle(cat);
            
            double diff = est - act;
            String diffText = diff >= 0 ? '-RM ${diff.abs().toStringAsFixed(0)}' : '+RM ${diff.abs().toStringAsFixed(0)}';
            Color diffColor = diff >= 0 ? greenAccent : redAccent;
            
            // To render progress bars relative to the highest value between est and act
            double maxVal = est > act ? est : act;
            if (maxVal == 0) maxVal = 1; // avoid division by zero
            
            double estPercent = est / maxVal;
            double actPercent = act / maxVal;

            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: _buildCategoryRow(
                icon: style['icon'],
                iconBg: style['iconBg'],
                iconColor: style['iconColor'],
                title: cat,
                estText: 'RM ${est.toStringAsFixed(0)}',
                actText: 'RM ${act.toStringAsFixed(0)}',
                diffText: diffText,
                diffColor: diffColor,
                estPercent: estPercent,
                actPercent: actPercent,
              ),
            );
          }).toList(),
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
    bool isOverBudget = _actualTotal > _estimatedTotal;
    
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: isOverBudget ? redAccent.withOpacity(0.1) : lightGreen.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isOverBudget ? redAccent.withOpacity(0.3) : lightGreen),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(isOverBudget ? Icons.warning_amber_rounded : Icons.check_circle_outline, color: isOverBudget ? redAccent : greenAccent, size: 18),
          const SizedBox(width: 8),
          Text(
            isOverBudget ? 'Warning! You are over budget.' : 'Great! You are within your budget.',
            style: TextStyle(
              color: isOverBudget ? redAccent : greenAccent,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
