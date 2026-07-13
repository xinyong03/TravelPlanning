import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../services/ai_service.dart';
import '../services/supabase_service.dart';
import '../services/places_service.dart';
import '../models/attraction.dart';
import 'attractions_screen.dart';


class CreateTripScreen extends StatefulWidget {
  const CreateTripScreen({super.key});

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  // State variables
  bool _isLoading = false;
  final _tripNameController = TextEditingController();
  String? _tripNameError;
  Timer? _debounce;
  String? _destination;
  DateTime? _startDate;
  DateTime? _endDate;
  
  String? _selectedTraveler;
  final Set<String> _selectedInterests = {};
  String? _selectedPace;
  
  String? _transportation;
  String? _accommodation;
  String? _budgetRange;
  List<Attraction>? _selectedAttractions;
  
  final _specialReqController = TextEditingController();
  FocusNode? _autoCompleteFocusNode;

  // Color Palette from previous designs
  final Color primaryTeal = const Color(0xFF0F766E); // Dark Teal
  final Color lightTeal = const Color(0xFFE6F4F1); // Very light teal background for selected items
  final Color borderTeal = const Color(0xFF4392A4);

  @override
  void dispose() {
    _debounce?.cancel();
    _tripNameController.dispose();
    _specialReqController.dispose();
    super.dispose();
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: (_startDate != null && _endDate != null) 
          ? DateTimeRange(start: _startDate!, end: _endDate!) 
          : null,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryTeal,
              onPrimary: Colors.white,
              onSurface: const Color(0xFF111111),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  String _calculateDuration() {
    if (_startDate == null || _endDate == null) return 'Select dates';
    final difference = _endDate!.difference(_startDate!).inDays;
    if (difference == 0) return '1 Day';
    return '${difference + 1} Days $difference Nights';
  }

  Future<void> _generateItinerary() async {
    // Validate required fields
    List<String> missingFields = [];
    if (_tripNameController.text.trim().isEmpty) missingFields.add('Trip Name');
    if (_destination == null || _destination!.trim().isEmpty) missingFields.add('Destination');
    if (_startDate == null || _endDate == null) missingFields.add('Dates');
    if (_selectedTraveler == null) missingFields.add('Number of Travelers');
    if (_selectedInterests.isEmpty) missingFields.add('Interests');
    if (_selectedPace == null) missingFields.add('Travel Pace');
    if (_accommodation == null) missingFields.add('Accommodation Type');
    if (_budgetRange == null || _budgetRange!.replaceAll('RM', '').trim().isEmpty) missingFields.add('Budget');
    if (_selectedAttractions == null || _selectedAttractions!.isEmpty) missingFields.add('Attractions');

    if (missingFields.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please complete the following required fields:\n${missingFields.join(', ')}'),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final tripTitle = _tripNameController.text.isNotEmpty
        ? _tripNameController.text
        : 'AI Trip to ${_destination?.split(',').first ?? 'Somewhere'}';

    try {
      // Step 0: Validate uniqueness before making expensive AI call
      final isDuplicate = await SupabaseService.isDuplicateTripName(tripTitle);
      if (isDuplicate) {
        if (mounted) setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('A trip with this name already exists. Please choose a different name.'),
              backgroundColor: Colors.redAccent,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }
    } catch (e) {
      print('Error checking duplicate trip name: $e');
    }

    // Step 1: Generate AI Itinerary
    String dates = 'Trip dates not added';
    if (_startDate != null && _endDate != null) {
      final format = DateFormat('d MMM');
      dates = '${format.format(_startDate!)} - ${format.format(_endDate!)}';
    }

    // Step 1: Call AI to generate itinerary text
    final List<String> attractionNames = _selectedAttractions
            ?.where((a) => a.isSelected)
            .map((a) => a.name)
            .toList() ??
        [];

    final aiResponse = await AIService.generateTripItinerary(
      destination: _destination ?? 'Seoul, South Korea',
      startDate: _startDate?.toString() ?? 'TBD',
      endDate: _endDate?.toString() ?? 'TBD',
      budget: _budgetRange ?? 'Standard',
      travelStyle: _selectedPace ?? 'Standard',
      travelers: _selectedTraveler ?? 'Solo',
      duration: _calculateDuration(),
      accommodation: _accommodation,
      selectedAttractions: attractionNames,
    );

    // Step 2: Fetch Destination Photo
    String tripImageUrl = 'https://images.unsplash.com/photo-1517154421773-0529f29ea451?q=80&w=600&auto=format&fit=crop';
    if (_destination != null && _destination!.isNotEmpty) {
      final fetchedImage = await PlacesService.fetchPlacePhotoUrl(_destination!);
      if (fetchedImage != null) {
        tripImageUrl = fetchedImage;
      }
    }

    // Step 3: Save trip to Supabase database
    Map<String, dynamic>? savedTrip;
    try {
      savedTrip = await SupabaseService.saveTrip(
        title: tripTitle,
        destination: _destination ?? 'Unknown',
        startDate: _startDate?.toIso8601String(),
        endDate: _endDate?.toIso8601String(),
        imageUrl: tripImageUrl,
        aiItinerary: aiResponse,
        travelerType: _selectedTraveler?.toLowerCase(),
        travelPace: _selectedPace?.toLowerCase(),
        accommodation: _accommodation,
        interests: _selectedInterests.toList(),
        specialRequirements: _specialReqController.text.isNotEmpty
            ? _specialReqController.text
            : null,
      );
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      if (mounted) {
        final errorMsg = e.toString().contains('DUPLICATE_TRIP_NAME') 
          ? 'A trip with this name already exists.'
          : 'Error saving trip: ${e.toString().replaceAll('PostgrestException(message: ', '')}';
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      return;
    }

    if (mounted) setState(() => _isLoading = false);

    if (mounted) {
      if (savedTrip == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save trip. Please check your connection.')),
        );
        return;
      }

      // Return the saved trip data (with real DB id) to MyTripsScreen
      Navigator.pop(context, {
        'id': savedTrip['id'].toString(),
        'title': tripTitle,
        'location': _destination ?? 'Unknown',
        'dates': dates,
        'image': savedTrip['image_url'],
        'aiItinerary': aiResponse ?? 'Failed to generate itinerary.',
        'status': 'Upcoming',
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: const Color(0xFFF7F9FA),
            elevation: 0,
            pinned: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFF2B3A4A)),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              'Create Your Trip',
              style: TextStyle(
                color: Color(0xFF2B3A4A),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            centerTitle: true,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 24),
                      
                      // Section 1: Trip Details
                      _buildSectionCard(
                        number: '1',
                        title: 'Trip Details',
                        isRequired: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Trip Name'),
                            TextField(
                              controller: _tripNameController,
                              onChanged: (val) {
                                if (_debounce?.isActive ?? false) _debounce!.cancel();
                                _debounce = Timer(const Duration(milliseconds: 500), () async {
                                  if (val.trim().isEmpty) {
                                    if (mounted) setState(() => _tripNameError = null);
                                    return;
                                  }
                                  final isDuplicate = await SupabaseService.isDuplicateTripName(val);
                                  if (mounted) {
                                    setState(() {
                                      _tripNameError = isDuplicate ? 'A trip with this name already exists' : null;
                                    });
                                  }
                                });
                              },
                              decoration: InputDecoration(
                                errorText: _tripNameError,
                                hintText: 'e.g. Summer Vacation in Seoul',
                                hintStyle: const TextStyle(color: Color(0xFF9EA7B8), fontSize: 13),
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
                                  borderSide: BorderSide(color: primaryTeal),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            
                            _buildLabel('Destination'),
                            Autocomplete<String>(
                              initialValue: TextEditingValue(text: _destination ?? ''),
                              optionsBuilder: (TextEditingValue textEditingValue) async {
                                if (_autoCompleteFocusNode != null && !_autoCompleteFocusNode!.hasFocus) {
                                  return const Iterable<String>.empty();
                                }
                                if (textEditingValue.text.isEmpty || textEditingValue.text == _destination) {
                                  return const Iterable<String>.empty();
                                }
                                return await PlacesService.fetchPlacePredictions(textEditingValue.text);
                              },
                              onSelected: (String selection) {
                                setState(() {
                                  _destination = selection;
                                });
                                FocusScope.of(context).unfocus(); // Dismiss keyboard and remove focus
                              },
                              fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                                _autoCompleteFocusNode = focusNode;
                                
                                return TextField(
                                  controller: controller,
                                  focusNode: focusNode,
                                  onEditingComplete: onEditingComplete,
                                  decoration: InputDecoration(
                                    hintText: 'Search destination...',
                                    hintStyle: const TextStyle(color: Color(0xFF9EA7B8), fontSize: 13),
                                    prefixIcon: const Icon(Icons.location_on_outlined, color: Color(0xFF64748B)),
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
                                      borderSide: BorderSide(color: primaryTeal),
                                    ),
                                  ),
                                );
                              },
                              optionsViewBuilder: (context, onSelected, options) {
                                return Align(
                                  alignment: Alignment.topLeft,
                                  child: Material(
                                    elevation: 4,
                                    borderRadius: BorderRadius.circular(8),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxHeight: 200, 
                                        maxWidth: MediaQuery.of(context).size.width - 40 // Matches padding
                                      ),
                                      child: ListView.builder(
                                        padding: EdgeInsets.zero,
                                        shrinkWrap: true,
                                        itemCount: options.length,
                                        itemBuilder: (BuildContext context, int index) {
                                          final String option = options.elementAt(index);
                                          return InkWell(
                                            onTap: () {
                                              onSelected(option);
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.all(16.0),
                                              decoration: const BoxDecoration(
                                                border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.location_city, size: 18, color: Color(0xFF64748B)),
                                                  const SizedBox(width: 12),
                                                  Expanded(child: Text(option, style: const TextStyle(fontSize: 14))),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            
                            _buildLabel('Travel Dates'),
                            GestureDetector(
                              onTap: _selectDateRange,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _buildDateBox(
                                      'Start Date',
                                      _startDate != null ? DateFormat('d MMM yyyy').format(_startDate!) : 'Select',
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('-', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                                  ),
                                  Expanded(
                                    child: _buildDateBox(
                                      'End Date',
                                      _endDate != null ? DateFormat('d MMM yyyy').format(_endDate!) : 'Select',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            
                            _buildLabel('Duration'),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: lightTeal,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _calculateDuration(),
                                style: TextStyle(
                                  color: primaryTeal,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            
                            _buildLabel('Number of Travelers'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildTravelerCard('Solo', Icons.person_outline),
                                _buildTravelerCard('Couple', Icons.people_outline),
                                _buildTravelerCard('Family', Icons.family_restroom_outlined),
                                _buildTravelerCard('Group', Icons.groups_outlined),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Section 2: Preferences
                      _buildSectionCard(
                        number: '2',
                        title: 'Preferences',
                        isRequired: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Interests (Select multiple)'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 12,
                              children: [
                                _buildInterestChip('Nature', Icons.eco_outlined),
                                _buildInterestChip('Food', Icons.restaurant_outlined),
                                _buildInterestChip('Shopping', Icons.shopping_bag_outlined),
                                _buildInterestChip('Culture', Icons.account_balance_outlined),
                                _buildInterestChip('Adventure', Icons.landscape_outlined),
                                _buildInterestChip('Nightlife', Icons.music_note_outlined),
                                _buildInterestChip('Photography', Icons.camera_alt_outlined),
                                _buildInterestChip('Historical', Icons.museum_outlined),
                              ],
                            ),
                            const SizedBox(height: 20),
                            
                            _buildLabel('Travel Pace'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildPaceCard('Relaxed', Icons.airline_seat_recline_normal),
                                _buildPaceCard('Moderate', Icons.directions_walk),
                                _buildPaceCard('Packed', Icons.directions_run),
                              ],
                            ),
                            const SizedBox(height: 20),
                            
                            const SizedBox(height: 20),
                            
                            _buildLabel('Accommodation Type'),
                            _buildDropdown(
                              value: _accommodation,
                              icon: Icons.hotel_outlined,
                              items: ['Hostel', '1-2 Star Hotel', '3-4 Star Hotel', '5 Star Luxury', 'Resort'],
                              onChanged: (val) => setState(() => _accommodation = val),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Section 3: Budget
                      _buildSectionCard(
                        number: '3',
                        title: 'Budget',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Budget (RM)', isRequired: true),
                            TextField(
                              keyboardType: TextInputType.number,
                              onChanged: (val) {
                                _budgetRange = 'RM $val';
                              },
                              decoration: InputDecoration(
                                hintText: 'E.g. 2500',
                                hintStyle: const TextStyle(color: Color(0xFF9EA7B8), fontSize: 13),
                                prefixIcon: Icon(Icons.attach_money, color: primaryTeal, size: 20),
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
                                  borderSide: BorderSide(color: primaryTeal),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            
                            _buildLabel('Special Requirements (Optional)'),
                            TextField(
                              controller: _specialReqController,
                              decoration: InputDecoration(
                                hintText: 'E.g. Vegetarian food, Child friendly...',
                                hintStyle: const TextStyle(color: Color(0xFF9EA7B8), fontSize: 13),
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
                                  borderSide: BorderSide(color: primaryTeal),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'The more details you provide, the better your itinerary will be!',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF94A3B8),
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Section 4: Attractions
                      _buildSectionCard(
                        number: '4',
                        title: 'Select attractions',
                        isRequired: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Choose the places you'd like to include in your trip.",
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 16),
                            InkWell(
                              onTap: () async {
                                if (_destination == null || _destination!.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Please select a destination first.')),
                                  );
                                  return;
                                }
                                
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AttractionsScreen(
                                      destination: _destination!,
                                      interests: _selectedInterests.toList(),
                                      preloadedAttractions: _selectedAttractions,
                                    ),
                                  ),
                                );

                                if (result != null && result is List<Attraction>) {
                                  setState(() {
                                    _selectedAttractions = result;
                                  });
                                }
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.account_balance, color: primaryTeal, size: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _selectedAttractions != null && _selectedAttractions!.where((a) => a.isSelected).isNotEmpty
                                            ? '${_selectedAttractions!.where((a) => a.isSelected).length} Attractions Selected'
                                            : 'Choose Attractions',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right, color: Color(0xFF0F172A)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      // Sticky Bottom Button Area
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _generateItinerary,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryTeal,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: _isLoading 
                            ? const SizedBox(
                                height: 20, 
                                width: 20, 
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Generate Itinerary',
                                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required String number, required String title, required Widget child, bool isRequired = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0).withOpacity(0.5)),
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
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: primaryTeal,
                child: Text(
                  number,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111111),
                ),
              ),
              if (isRequired)
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Text(
                    '*',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildLabel(String text, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
          if (isRequired)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Text(
                '*',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required IconData icon,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: const Text('Please select', style: TextStyle(color: Color(0xFF9EA7B8), fontSize: 14)),
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Row(
                children: [
                  Icon(icon, size: 20, color: const Color(0xFF64748B)),
                  const SizedBox(width: 12),
                  Text(item, style: const TextStyle(fontSize: 14, color: Color(0xFF111111))),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildDateBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined, size: 18, color: Color(0xFF64748B)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF111111)),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTravelerCard(String label, IconData icon) {
    final isSelected = _selectedTraveler == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedTraveler = label),
      child: Container(
        width: 75,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? lightTeal : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? primaryTeal : const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? primaryTeal : const Color(0xFF64748B), size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? primaryTeal : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaceCard(String label, IconData icon) {
    final isSelected = _selectedPace == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedPace = label),
      child: Container(
        width: 105,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? lightTeal : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? primaryTeal : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? primaryTeal : const Color(0xFF64748B), size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? primaryTeal : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterestChip(String label, IconData icon) {
    final isSelected = _selectedInterests.contains(label);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedInterests.remove(label);
          } else {
            _selectedInterests.add(label);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? lightTeal : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? primaryTeal : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? primaryTeal : const Color(0xFF64748B)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? primaryTeal : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
