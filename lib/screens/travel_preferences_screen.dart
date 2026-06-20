import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/supabase_service.dart';

class TravelPreferencesScreen extends StatefulWidget {
  const TravelPreferencesScreen({super.key});

  @override
  State<TravelPreferencesScreen> createState() => _TravelPreferencesScreenState();
}

class _TravelPreferencesScreenState extends State<TravelPreferencesScreen> {
  // Destinations
  final List<Map<String, String>> _destinations = [
    {
      'name': 'Europe',
      'image': 'https://images.unsplash.com/photo-1499856871958-5b9627545d1a?q=80&w=300&auto=format&fit=crop'
    },
    {
      'name': 'Asia',
      'image': 'https://images.unsplash.com/photo-1542051812871-7575058aa0eb?q=80&w=300&auto=format&fit=crop'
    },
    {
      'name': 'N. America',
      'image': 'https://images.unsplash.com/photo-1496442226666-8d4d0e62e6e9?q=80&w=300&auto=format&fit=crop'
    },
    {
      'name': 'Islands',
      'image': 'https://images.unsplash.com/photo-1537996194471-e657df975ab4?q=80&w=300&auto=format&fit=crop'
    },
    {
      'name': 'Mountains',
      'image': 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?q=80&w=300&auto=format&fit=crop'
    },
    {
      'name': 'Beaches',
      'image': 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?q=80&w=300&auto=format&fit=crop'
    },
    {
      'name': 'Safari',
      'image': 'https://images.unsplash.com/photo-1516426122078-c23e76319801?q=80&w=300&auto=format&fit=crop'
    },
  ];
  Set<String> _selectedDestinations = {'N. America'};

  // Travel Styles
  final List<Map<String, dynamic>> _travelStyles = [
    {'name': 'Luxury', 'icon': Icons.diamond_outlined},
    {'name': 'Budget', 'icon': Icons.savings_outlined},
    {'name': 'Adventure', 'icon': Icons.explore_outlined},
    {'name': 'Relaxation', 'icon': Icons.spa_outlined},
    {'name': 'Cultural', 'icon': Icons.museum_outlined},
  ];
  Set<String> _selectedStyles = {'Adventure', 'Cultural'};

  // Dietary Preferences
  final List<String> _dietaryPrefs = [
    'No Restrictions',
    'Vegan',
    'Vegetarian',
    'Halal',
    'Gluten-Free'
  ];
  Set<String> _selectedDiets = {'No Restrictions'};

  // Accommodation Types
  final List<Map<String, dynamic>> _accommodations = [
    {'name': 'Boutique Hotels', 'icon': Icons.apartment},
    {'name': 'Hostels', 'icon': Icons.bed_outlined},
    {'name': 'Private Villas', 'icon': Icons.home_work_outlined},
    {'name': 'Eco-lodges', 'icon': Icons.nature_people_outlined},
  ];
  Set<String> _selectedAccommodations = {'Boutique Hotels', 'Private Villas'};

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Try to load from database first
    final dbPrefs = await SupabaseService.getUserPreferences();
    if (dbPrefs != null) {
      setState(() {
        _selectedDestinations = (dbPrefs['preferred_destinations'] as List<dynamic>?)?.map((e) => e.toString()).toSet() ?? {'N. America'};
        _selectedStyles = (dbPrefs['travel_styles'] as List<dynamic>?)?.map((e) => e.toString()).toSet() ?? {'Adventure', 'Cultural'};
        _selectedDiets = (dbPrefs['dietary_preferences'] as List<dynamic>?)?.map((e) => e.toString()).toSet() ?? {'No Restrictions'};
        _selectedAccommodations = (dbPrefs['accommodation_types'] as List<dynamic>?)?.map((e) => e.toString()).toSet() ?? {'Boutique Hotels', 'Private Villas'};
      });
      return;
    }

    // Fallback to local storage
    setState(() {
      _selectedDestinations = (prefs.getStringList('pref_destinations') ?? ['N. America']).toSet();
      _selectedStyles = (prefs.getStringList('pref_styles') ?? ['Adventure', 'Cultural']).toSet();
      _selectedDiets = (prefs.getStringList('pref_diets') ?? ['No Restrictions']).toSet();
      _selectedAccommodations = (prefs.getStringList('pref_accommodations') ?? ['Boutique Hotels', 'Private Villas']).toSet();
    });
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('pref_destinations', _selectedDestinations.toList());
    await prefs.setStringList('pref_styles', _selectedStyles.toList());
    await prefs.setStringList('pref_diets', _selectedDiets.toList());
    await prefs.setStringList('pref_accommodations', _selectedAccommodations.toList());
    
    // Save to database
    await SupabaseService.saveUserPreferences(
      destinations: _selectedDestinations.toList(),
      styles: _selectedStyles.toList(),
      diets: _selectedDiets.toList(),
      accommodations: _selectedAccommodations.toList(),
    );
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preferences saved successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'TravelNova',
          style: TextStyle(
            color: Color(0xFF0F292F),
            fontWeight: FontWeight.w900,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFFE2E8F0),
              child: Icon(Icons.person, color: Colors.grey, size: 20),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Travel Preferences',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F292F),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Customize your experience to discover the perfect journey.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 32),
                
                _buildSectionTitle('Preferred Destinations'),
                const SizedBox(height: 16),
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _destinations.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 16),
                    itemBuilder: (context, index) {
                      final dest = _destinations[index];
                      final isSelected = _selectedDestinations.contains(dest['name']);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedDestinations.remove(dest['name']);
                            } else {
                              _selectedDestinations.add(dest['name']!);
                            }
                          });
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? const Color(0xFF4392A4) : Colors.transparent,
                                  width: 2,
                                ),
                                image: DecorationImage(
                                  image: NetworkImage(dest['image']!),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              dest['name']!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                color: isSelected ? const Color(0xFF4392A4) : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                
                const SizedBox(height: 32),
                _buildSectionTitle('Travel Style'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _travelStyles.map((style) {
                    final isSelected = _selectedStyles.contains(style['name']);
                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedStyles.remove(style['name']);
                          } else {
                            _selectedStyles.add(style['name']);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF98E2ED) : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              style['icon'],
                              size: 16,
                              color: isSelected ? const Color(0xFF0F4C5C) : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              style['name'],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: isSelected ? const Color(0xFF0F4C5C) : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 32),
                _buildSectionTitle('Dietary Preferences'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _dietaryPrefs.map((diet) {
                    final isSelected = _selectedDiets.contains(diet);
                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedDiets.remove(diet);
                          } else {
                            _selectedDiets.add(diet);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF98E2ED) : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          diet,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isSelected ? const Color(0xFF0F4C5C) : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 32),
                _buildSectionTitle('Accommodation Type'),
                const SizedBox(height: 16),
                Column(
                  children: _accommodations.map((acc) {
                    final isSelected = _selectedAccommodations.contains(acc['name']);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF0F4F8)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.01),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListTile(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedAccommodations.remove(acc['name']);
                            } else {
                              _selectedAccommodations.add(acc['name']);
                            }
                          });
                        },
                        leading: Icon(
                          acc['icon'],
                          color: const Color(0xFF4392A4),
                        ),
                        title: Text(
                          acc['name'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F292F),
                          ),
                        ),
                        trailing: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF0F4C5C) : Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF0F4C5C) : const Color(0xFFD1D5DB),
                            ),
                          ),
                          child: isSelected
                              ? const Icon(Icons.check, size: 16, color: Colors.white)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          
          // Save Button
          Positioned(
            bottom: 20,
            right: 20,
            child: ElevatedButton(
              onPressed: _savePreferences,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F4C5C), // Dark teal
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'Save Preferences',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 16, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF0F292F),
      ),
    );
  }
}
