import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supabase_service.dart';
import '../services/places_service.dart';
import '../services/pdf_service.dart';
import 'add_note_screen.dart';

class ItineraryScreen extends StatefulWidget {
  final String title;
  final String location;
  final String dates;
  final String imageUrl;
  final String? aiGeneratedItinerary;
  final String? tripId;

  const ItineraryScreen({
    super.key,
    required this.title,
    required this.location,
    required this.dates,
    required this.imageUrl,
    this.aiGeneratedItinerary,
    this.tripId,
  });

  @override
  State<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends State<ItineraryScreen> {
  final Color primaryTeal = const Color(0xFF0F766E);
  final Color lightTeal = const Color(0xFFE6F4F1);
  
  int _selectedTabIndex = 0;
  int _selectedDayIndex = 0;

  List<Map<String, dynamic>> _itineraryDays = [];
  Map<String, dynamic>? _tripDetails;
  bool _isJsonMode = false;
  bool _isGeneratingPdf = false;
  Set<String> _expandedBudgetDays = {};
  bool _isDeleteMode = false;
  Set<String> _selectedActivityIds = {};
  
  List<Map<String, dynamic>> _notes = [];
  bool _isLoadingNotes = false;
  
  String _selectedRecommendationCategory = 'All';

  @override
  void initState() {
    super.initState();
    _parseItinerary();
    if (widget.tripId != null) {
      _loadNotes();
    }
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoadingNotes = true);
    final notes = await SupabaseService.getTripNotes(widget.tripId!);
    if (mounted) {
      setState(() {
        _notes = notes;
        _isLoadingNotes = false;
      });
    }
  }

  void _parseItinerary() async {
    if (widget.tripId != null) {
      final relationalData = await SupabaseService.getTripItinerary(widget.tripId!);
      if (relationalData.isNotEmpty) {
        if (mounted) {
          setState(() {
            _itineraryDays = relationalData.map((day) {
              List<dynamic> activities = day['trip_activities'] ?? [];
              return {
                'day': 'Day ${day['day_number']}',
                'title': day['title'] ?? 'Day ${day['day_number']}',
                'id': day['id'],
                'activities': activities.map((activity) {
                  return {
                    'id': activity['id'],
                    'time': activity['time_of_day'],
                    'title': activity['description'],
                    'desc': activity['notes'],
                    'location': activity['location'],
                    'is_attraction': (activity['location'] != null && activity['location'].toString().trim().isNotEmpty)
                  };
                }).toList()..sort((a, b) => (a['time'] ?? '').toString().compareTo((b['time'] ?? '').toString()))
              };
            }).toList();
            _isJsonMode = true;
          });
        }
        
        // Try to parse trip_details from the JSON even if we use relational data
        _parseTripDetailsOnly();
        return;
      }
    }

    _parseJsonFallback();
  }

  void _parseTripDetailsOnly() {
    if (widget.aiGeneratedItinerary != null) {
      try {
        String cleanJson = widget.aiGeneratedItinerary!.trim();
        if (cleanJson.startsWith('```')) {
          cleanJson = cleanJson.replaceAll(RegExp(r'^```(json)?\n?', multiLine: true), '');
          cleanJson = cleanJson.replaceAll(RegExp(r'\n?```$'), '');
        }
        dynamic parsed = jsonDecode(cleanJson);
        if (parsed is List && parsed.isNotEmpty && parsed.first is Map && parsed.first.containsKey('itinerary')) {
          parsed = parsed.first;
        }
        if (parsed is Map && parsed.containsKey('trip_details')) {
          setState(() {
            _tripDetails = Map<String, dynamic>.from(parsed['trip_details']);
          });
        }
      } catch (_) {}
    }
  }

  void _parseJsonFallback() {
    if (widget.aiGeneratedItinerary != null) {
      try {
        String cleanJson = widget.aiGeneratedItinerary!.trim();
        // Remove potential markdown wrappers
        if (cleanJson.startsWith('```')) {
          cleanJson = cleanJson.replaceAll(RegExp(r'^```(json)?\n?', multiLine: true), '');
          cleanJson = cleanJson.replaceAll(RegExp(r'\n?```$'), '');
        }
        
        dynamic parsed = jsonDecode(cleanJson);
        
        // If the AI mistakenly wrapped the entire object in an array, unwrap it
        if (parsed is List && parsed.isNotEmpty && parsed.first is Map && parsed.first.containsKey('itinerary')) {
          parsed = parsed.first;
        }
        
        if (mounted) {
          setState(() {
            if (parsed is Map) {
              if (parsed.containsKey('itinerary') && parsed['itinerary'] is List) {
                _itineraryDays = List<dynamic>.from(parsed['itinerary'])
                    .where((day) => day is Map)
                    .map((day) => Map<String, dynamic>.from(day))
                    .toList();
              } else {
                _itineraryDays = [];
              }
              
              if (parsed.containsKey('trip_details') && parsed['trip_details'] is Map) {
                _tripDetails = Map<String, dynamic>.from(parsed['trip_details']);
              } else {
                _tripDetails = {};
              }
            } else if (parsed is List) {
              _itineraryDays = parsed
                  .where((day) => day is Map)
                  .map((day) => Map<String, dynamic>.from(day))
                  .toList();
            }
            
            // Ensure activities are sorted by time
            for (var day in _itineraryDays) {
              if (day['activities'] != null && day['activities'] is List) {
                day['activities'].sort((a, b) => (a['time'] ?? '').toString().compareTo((b['time'] ?? '').toString()));
              }
            }
            
            _isJsonMode = true;
          });
        }
      } catch (e) {
        print("Failed to parse JSON itinerary: $e");
        if (mounted) {
          setState(() {
            _isJsonMode = false;
          });
        }
        _loadMockData(); // Fallback
      }
    } else {
      _loadMockData();
    }
  }

  IconData _getIconData(String? iconName) {
    switch (iconName) {
      case 'flight_land': return Icons.flight_land;
      case 'location_on_outlined': return Icons.location_on_outlined;
      case 'shopping_bag_outlined': return Icons.shopping_bag_outlined;
      case 'account_balance_outlined': return Icons.account_balance_outlined;
      case 'home_work_outlined': return Icons.home_work_outlined;
      case 'local_cafe_outlined': return Icons.local_cafe_outlined;
      case 'ramen_dining_outlined': return Icons.ramen_dining_outlined;
      case 'music_note_outlined': return Icons.music_note_outlined;
      case 'directions_boat_outlined': return Icons.directions_boat_outlined;
      case 'architecture': return Icons.architecture;
      case 'menu_book_outlined': return Icons.menu_book_outlined;
      case 'attractions_outlined': return Icons.attractions_outlined;
      case 'flight_takeoff': return Icons.flight_takeoff;
      case 'restaurant': return Icons.restaurant;
      case 'hotel': return Icons.hotel;
      case 'directions_transit': return Icons.directions_transit;
      case 'map': return Icons.map;
      default: return Icons.circle_outlined;
    }
  }

  void _loadMockData() {
    if (mounted) {
      setState(() {
        _itineraryDays = [
          {
            'day': 'Day 1',
            'date': '20 Jun',
            'title': 'Arrival',
            'activities': [
              {'time': '08:00', 'desc': 'Airport pick up', 'icon': 'flight_land', 'color': 'teal'},
              {'time': '08:30', 'desc': 'Breakfast at a local restaurant', 'icon': 'restaurant', 'color': 'teal'},
              {'time': '09:30', 'desc': 'Check in at The Sun Hotel & Spa', 'icon': 'hotel', 'color': 'teal'},
              {'time': '12:00', 'desc': 'Journey to Nusa Penida', 'icon': 'directions_boat', 'color': 'teal'},
              {'time': '13:00', 'desc': 'Enjoy the nature of Nusa Penida Island', 'icon': 'landscape', 'color': 'teal'},
              {'time': '15:30', 'desc': 'Journey to Melasti Beach', 'icon': 'directions_car', 'color': 'teal'},
              {'time': '16:30', 'desc': 'Dinner in Melasti Beach while enjoying the sunset', 'icon': 'restaurant', 'color': 'teal'},
              {'time': '19:00', 'desc': 'Heading back to the hotel', 'icon': 'hotel', 'color': 'teal'},
            ]
          },
          {
            'day': 'Day 2',
            'date': '21 Jun',
            'title': 'Explore',
            'activities': [
              {'time': '09:00', 'desc': 'Breakfast', 'icon': 'local_cafe', 'color': 'teal'},
              {'time': '10:30', 'desc': 'Cultural Tour', 'icon': 'account_balance', 'color': 'teal'},
              {'time': '13:00', 'desc': 'Lunch', 'icon': 'restaurant', 'color': 'teal'},
            ]
          },
        ];
      });
    }
  }

  void _openGoogleMaps(String query) async {
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open Google Maps.')));
      }
    }
  }

  void _openTripRouteMap() async {
    List<String> locations = [];
    
    if (_itineraryDays.isNotEmpty && _selectedDayIndex >= 0 && _selectedDayIndex < _itineraryDays.length) {
      var day = _itineraryDays[_selectedDayIndex];
      if (day['activities'] != null) {
        for (var activity in day['activities']) {
          if (activity['location'] != null && activity['location'].toString().isNotEmpty) {
            locations.add(activity['location'].toString());
          } else if (activity['title'] != null && activity['title'].toString().isNotEmpty) {
            if (activity['is_attraction'] == true || activity['Is_attraction'] == true || activity['title'].toString().toLowerCase().contains('hotel') || activity['title'].toString().toLowerCase().contains('airport')) {
              locations.add('${activity['title']} ${widget.location}');
            }
          }
        }
      }
    }
    
    if (locations.isEmpty) {
      locations.add(widget.location);
    }

    String origin = Uri.encodeComponent(locations.first);
    String destination = Uri.encodeComponent(locations.last);
    
    String urlStr = 'https://www.google.com/maps/dir/?api=1&origin=$origin&destination=$destination';
    
    if (locations.length > 2) {
      List<String> waypoints = locations.sublist(1, locations.length - 1);
      if (waypoints.length > 9) {
        waypoints = waypoints.sublist(0, 9);
      }
      String waypointsStr = waypoints.map((w) => Uri.encodeComponent(w)).join('|');
      urlStr += '&waypoints=$waypointsStr';
    }
    
    final url = Uri.parse(urlStr);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open Google Maps.')));
      }
    }
  }

  void _editActivity(int dayIndex, int activityIndex) {
    final activity = _itineraryDays[dayIndex]['activities'][activityIndex];
    final timeController = TextEditingController(text: activity['time']?.toString() ?? '');
    final titleController = TextEditingController(text: activity['title']?.toString() ?? '');
    final descController = TextEditingController(text: activity['desc']?.toString() ?? '');
    final locationController = TextEditingController(text: activity['location']?.toString() ?? '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Activity'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: timeController,
                readOnly: true,
                decoration: const InputDecoration(labelText: 'Time (e.g. 14:00)', border: OutlineInputBorder()),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (time != null) {
                    timeController.text = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              Autocomplete<String>(
                initialValue: TextEditingValue(text: locationController.text),
                optionsBuilder: (TextEditingValue textEditingValue) async {
                  if (textEditingValue.text.length < 2) {
                    return const Iterable<String>.empty();
                  }
                  return await PlacesService.fetchPlacePredictions('${textEditingValue.text} in ${widget.location}');
                },
                onSelected: (String selection) {
                  locationController.text = selection;
                },
                fieldViewBuilder: (BuildContext context, TextEditingController fieldTextEditingController, FocusNode fieldFocusNode, VoidCallback onFieldSubmitted) {
                  return TextField(
                    controller: fieldTextEditingController,
                    focusNode: fieldFocusNode,
                    decoration: const InputDecoration(
                      labelText: 'Search Exact Place', 
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.search, size: 20, color: Color(0xFF0F766E)),
                    ),
                    onChanged: (value) {
                      locationController.text = value;
                    },
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _itineraryDays[dayIndex]['activities'][activityIndex]['time'] = timeController.text;
                _itineraryDays[dayIndex]['activities'][activityIndex]['title'] = titleController.text;
                _itineraryDays[dayIndex]['activities'][activityIndex]['desc'] = descController.text;
                _itineraryDays[dayIndex]['activities'][activityIndex]['location'] = locationController.text;
                if (locationController.text.trim().isNotEmpty) {
                  _itineraryDays[dayIndex]['activities'][activityIndex]['is_attraction'] = true;
                }
                
                // Sort by time
                _itineraryDays[dayIndex]['activities'].sort((a, b) => (a['time'] ?? '').toString().compareTo((b['time'] ?? '').toString()));
              });
              Navigator.pop(context);
              
              if (widget.tripId != null) {
                if (activity['id'] != null) {
                  // Update relational table directly
                  await SupabaseService.updateActivity(activity['id'], {
                    'time_of_day': timeController.text,
                    'description': titleController.text,
                    'notes': descController.text,
                    'location': locationController.text,
                  });
                } else {
                  // Fallback for old JSON itineraries
                  await SupabaseService.updateTripItinerary(widget.tripId!, jsonEncode(_itineraryDays));
                }
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Changes saved to database!')));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryTeal),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _addActivity(int dayIndex) {
    final timeController = TextEditingController();
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final locationController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Activity'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: timeController,
                readOnly: true,
                decoration: const InputDecoration(labelText: 'Time (e.g. 14:00)', border: OutlineInputBorder()),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (time != null) {
                    timeController.text = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              Autocomplete<String>(
                optionsBuilder: (TextEditingValue textEditingValue) async {
                  if (textEditingValue.text.length < 2) {
                    return const Iterable<String>.empty();
                  }
                  return await PlacesService.fetchPlacePredictions('${textEditingValue.text} in ${widget.location}');
                },
                onSelected: (String selection) {
                  locationController.text = selection;
                },
                fieldViewBuilder: (BuildContext context, TextEditingController fieldTextEditingController, FocusNode fieldFocusNode, VoidCallback onFieldSubmitted) {
                  return TextField(
                    controller: fieldTextEditingController,
                    focusNode: fieldFocusNode,
                    decoration: const InputDecoration(
                      labelText: 'Search Exact Place', 
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.search, size: 20, color: Color(0xFF0F766E)),
                    ),
                    onChanged: (value) {
                      locationController.text = value;
                    },
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              final newActivity = {
                'time': timeController.text,
                'title': titleController.text,
                'desc': descController.text,
                'location': locationController.text,
                'is_attraction': locationController.text.trim().isNotEmpty,
                'icon': 'location_on', // Default icon
                'color': 'blue'
              };

              Navigator.pop(context);

              if (widget.tripId != null) {
                final dayId = _itineraryDays[dayIndex]['id'];
                if (dayId != null) {
                  // Save to relational table
                  final savedActivity = await SupabaseService.addActivity({
                    'day_id': dayId,
                    'time_of_day': timeController.text,
                    'description': titleController.text,
                    'notes': descController.text,
                    'location': locationController.text,
                  });
                  if (savedActivity != null) {
                    newActivity['id'] = savedActivity['id'];
                  }
                }
              }

              setState(() {
                _itineraryDays[dayIndex]['activities'] ??= [];
                _itineraryDays[dayIndex]['activities'].add(newActivity);
                // Sort by time
                _itineraryDays[dayIndex]['activities'].sort((a, b) => (a['time'] ?? '').toString().compareTo((b['time'] ?? '').toString()));
              });

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activity added!')));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryTeal),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F9FA),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Color(0xFF111111), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Info
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111111),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.location}  •  ${_tripDetails?['duration'] ?? '5 Days 4 Nights'}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF475569),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),

                  // Stats Row
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(child: _buildStatItem('Total Budget', _tripDetails?['budget'] ?? 'RM 4,280', primaryTeal)),
                          _buildDivider(),
                          Expanded(child: _buildStatItem('Travelers', _tripDetails?['travelers'] ?? '2 People', const Color(0xFF111111))),
                          _buildDivider(),
                          Expanded(child: _buildStatItem('Duration', _tripDetails?['duration']?.replaceAll(' Days', 'D')?.replaceAll(' Nights', 'N')?.replaceAll(' Day', 'D')?.replaceAll(' Night', 'N') ?? '5D 4N', const Color(0xFF111111))),
                          _buildDivider(),
                          Expanded(child: _buildStatItem('Travel Pace', _tripDetails?['pace']?.toString().split(' ').first ?? 'Moderate', const Color(0xFF111111))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Custom Tabs
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildTabItem(0, 'Itinerary'),
                        _buildTabItem(1, 'Budget Breakdown'),
                        _buildTabItem(2, 'Recommended'),
                        _buildTabItem(3, 'Notes'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 24),

                  // Hero Image
                  if (_selectedTabIndex == 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Stack(
                        children: [
                          Container(
                            height: 180,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              image: DecorationImage(
                                image: NetworkImage(widget.imageUrl),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: InkWell(
                              onTap: _openTripRouteMap,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4),
                                  ],
                                ),
                                child: Row(
                                  children: const [
                                    Icon(Icons.map_outlined, size: 16, color: Color(0xFF334155)),
                                    SizedBox(width: 4),
                                    Text('View Map', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_selectedTabIndex == 0)
                    const SizedBox(height: 24),

                  // Itinerary List
                  if (_selectedTabIndex == 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: widget.aiGeneratedItinerary != null && !_isJsonMode
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFF1F5F9)),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10, offset: const Offset(0, 4)),
                              ],
                            ),
                            child: SelectableText(
                              widget.aiGeneratedItinerary!,
                              style: const TextStyle(fontSize: 14, color: Color(0xFF334155), height: 1.6),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Day Pills
                              if (_itineraryDays.isNotEmpty)
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: List.generate(_itineraryDays.length, (index) {
                                      final day = _itineraryDays[index];
                                      final isSelected = _selectedDayIndex == index;
                                      return GestureDetector(
                                        onTap: () => setState(() => _selectedDayIndex = index),
                                        child: Container(
                                          margin: const EdgeInsets.only(right: 12),
                                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: isSelected ? primaryTeal : Colors.transparent,
                                            borderRadius: BorderRadius.circular(24),
                                            border: Border.all(color: isSelected ? primaryTeal : const Color(0xFFE2E8F0)),
                                          ),
                                          child: Text(
                                            day['day']?.toString() ?? 'Day ${index + 1}',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: isSelected ? Colors.white : const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              const SizedBox(height: 24),
                              
                              if (_itineraryDays.isNotEmpty)
                                Row(
                                  children: [
                                    const SizedBox(width: 57), // Align with timeline line
                                    Text(
                                      _itineraryDays[_selectedDayIndex]['date'] ?? '',
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 16),
                              
                              if (_itineraryDays.isNotEmpty)
                                _buildTimelineList(_itineraryDays[_selectedDayIndex]['activities'] ?? _itineraryDays[_selectedDayIndex]['Activities'] ?? []),
                            ],
                          ),
                    ),
                    
                  if (_selectedTabIndex == 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: _buildBudgetBreakdown(),
                    ),
                    
                  if (_selectedTabIndex == 2)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: _buildRecommendedTab(),
                    ),
                    
                  if (_selectedTabIndex == 3)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: _buildNotesTab(),
                    ),
                    
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
          
          // Bottom Sticky Buttons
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
            child: _isDeleteMode 
            ? Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _isDeleteMode = false;
                          _selectedActivityIds.clear();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Cancel', style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _selectedActivityIds.isEmpty ? null : () async {
                         if (widget.tripId != null) {
                            await SupabaseService.deleteActivities(_selectedActivityIds.toList());
                         }
                         setState(() {
                            for (var day in _itineraryDays) {
                                if (day['activities'] != null) {
                                    day['activities'].removeWhere((act) => act['id'] != null && _selectedActivityIds.contains(act['id'].toString()));
                                }
                            }
                            _isDeleteMode = false;
                            _selectedActivityIds.clear();
                         });
                         if (mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activities deleted')));
                         }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Delete Selected', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          builder: (BuildContext context) {
                            return SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 16.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 4,
                                      margin: const EdgeInsets.only(bottom: 16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE2E8F0),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.add_circle_outline, color: Color(0xFF334155)),
                                      title: const Text('Add Activity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B))),
                                      subtitle: const Text('Add a new activity to your trip', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                                      onTap: () {
                                        Navigator.pop(context);
                                        _addActivity(_selectedDayIndex);
                                      },
                                    ),
                                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                    ListTile(
                                      leading: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                                      title: const Text('Delete Activity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFFEF4444))),
                                      subtitle: const Text('Select activities to remove', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                                      onTap: () {
                                        Navigator.pop(context);
                                        setState(() {
                                          _isDeleteMode = true;
                                          _selectedActivityIds.clear();
                                        });
                                      },
                                    ),
                                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                    ListTile(
                                      leading: const Icon(Icons.autorenew, color: Color(0xFF334155)),
                                      title: const Text('Regenerate Itinerary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B))),
                                      subtitle: const Text('AI will create a new itinerary', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                                      onTap: () {
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Regenerate Itinerary coming soon!')));
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center, 
                        children: [
                          Icon(Icons.edit_outlined, color: Color(0xFF334155), size: 18), 
                          SizedBox(width: 4), 
                          Text('Edit', style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.bold, fontSize: 13))
                        ]
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isGeneratingPdf ? null : () async {
                      setState(() => _isGeneratingPdf = true);
                      try {
                        await PdfService.generateAndDownloadItinerary(
                          title: widget.title,
                          location: widget.location,
                          dates: widget.dates,
                          tripDetails: _tripDetails,
                          itineraryDays: _itineraryDays,
                        );
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to generate PDF: $e')),
                          );
                        }
                      } finally {
                        if (mounted) {
                          setState(() => _isGeneratingPdf = false);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryTeal,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _isGeneratingPdf
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center, 
                          children: [
                            Icon(Icons.download_rounded, color: Colors.white, size: 18), 
                            SizedBox(width: 4), 
                            Text('Download', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))
                          ]
                        ),
                  ),
                ),

              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color valueColor) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 13, color: valueColor, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 24,
      width: 1,
      color: const Color(0xFFF1F5F9),
    );
  }

  Widget _buildTabItem(int index, String title) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? primaryTeal : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? primaryTeal : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineList(List<dynamic> activities) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: activities.length,
      itemBuilder: (context, index) {
        final activity = activities[index];
        final isFirst = index == 0;
        final isLast = index == activities.length - 1;
        
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Time Text
              SizedBox(
                width: 45,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    activity['time'] ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              
              // Timeline Node & Line
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    // Top line
                    Container(
                      width: 2,
                      height: 12,
                      color: isFirst ? Colors.transparent : primaryTeal.withOpacity(0.5),
                    ),
                    // Node
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: primaryTeal, width: 2),
                        color: Colors.white,
                      ),
                      child: Center(
                        child: Icon(
                          _getIconData(activity['icon']?.toString()),
                          size: 10,
                          color: primaryTeal,
                        ),
                      ),
                    ),
                    // Bottom line
                    Expanded(
                      child: Container(
                        width: 2,
                        color: isLast ? Colors.transparent : primaryTeal.withOpacity(0.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              
              // Description
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 28.0, top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Always show title and description
                      GestureDetector(
                        onTap: () => _editActivity(_selectedDayIndex, index),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (activity['title'] != null && activity['title'].toString().isNotEmpty)
                                    Text(
                                      activity['title'],
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: Color(0xFF111111),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  if (activity['title'] != null && activity['title'].toString().isNotEmpty)
                                    const SizedBox(height: 4),
                                  Text(
                                    activity['desc'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF334155),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _isDeleteMode
                              ? Checkbox(
                                  value: _selectedActivityIds.contains(activity['id']?.toString() ?? index.toString()),
                                  onChanged: (bool? value) {
                                    setState(() {
                                      final id = activity['id']?.toString() ?? index.toString();
                                      if (value == true) {
                                        _selectedActivityIds.add(id);
                                      } else {
                                        _selectedActivityIds.remove(id);
                                      }
                                    });
                                  },
                                  activeColor: Colors.red,
                                )
                              : IconButton(
                                  icon: const Icon(Icons.more_vert, color: Color(0xFF94A3B8), size: 20),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _editActivity(_selectedDayIndex, index),
                                ),
                          ],
                        ),
                      ),
                      
                      // Show map card only for attractions
                      if (activity['is_attraction'] == true || activity['Is_attraction'] == true || (activity['location'] != null && activity['location'].toString().trim().isNotEmpty)) ...[
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () {
                            final searchQuery = (activity['location'] != null && activity['location'].toString().isNotEmpty) 
                                ? activity['location'] 
                                : '${activity['title']} ${widget.location}';
                            _openGoogleMaps(searchQuery);
                          },
                          onLongPress: () => _editActivity(_selectedDayIndex, index),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.02),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: AttractionImage(
                                    attractionName: (activity['location'] != null && activity['location'].toString().isNotEmpty) 
                                        ? activity['location'] 
                                        : '${activity['title'] ?? 'landmark'} ${widget.location}',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              (activity['location'] != null && activity['location'].toString().isNotEmpty) 
                                                  ? activity['location'].toString().split(',').first 
                                                  : activity['title'] ?? '',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                color: Color(0xFF0F766E),
                                                fontWeight: FontWeight.bold,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              const Icon(Icons.star, color: Colors.amber, size: 14),
                                              const SizedBox(width: 2),
                                              Text(
                                                '${activity['rating'] ?? '4.5'}',
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFF59E0B)),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'View on Google Maps',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF0F766E),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Align(
                                  alignment: Alignment.center,
                                  child: Icon(Icons.map_outlined, color: Color(0xFF0F766E), size: 20),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- Budget Breakdown UI Methods ---

  Widget _buildBudgetBreakdown() {
    final breakdown = _tripDetails?['budget_breakdown'] ?? {};
    final totalBudgetStr = breakdown['total_budget'] ?? 'RM 4,280';
    final estimatedBalance = breakdown['estimated_balance'] ?? 'RM 320';
    
    final categories = breakdown['categories'] ?? {
      "Accommodation": {"amount": "RM 1,680", "percentage": 39},
      "Food & Dining": {"amount": "RM 1,120", "percentage": 26},
      "Transport": {"amount": "RM 780", "percentage": 18},
      "Attractions & Activities": {"amount": "RM 420", "percentage": 10},
      "Shopping": {"amount": "RM 200", "percentage": 5},
      "Others": {"amount": "RM 80", "percentage": 2}
    };
    
    final dailyBreakdown = breakdown['daily_breakdown'] ?? {
      "Day 1": {"total": "RM 780", "details": []},
      "Day 2": {"total": "RM 860", "details": []},
      "Day 3": {"total": "RM 840", "details": []},
      "Day 4": {"total": "RM 900", "details": []},
      "Day 5": {"total": "RM 580", "details": []}
    };

    double _getPercentage(dynamic value, double fallback) {
      if (value == null) return fallback;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value.replaceAll(RegExp(r'[^0-9.]'), '')) ?? fallback;
      return fallback;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Budget Overview Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Budget Overview',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 0,
                            centerSpaceRadius: 45,
                            startDegreeOffset: -90,
                            sections: [
                              PieChartSectionData(color: const Color(0xFF3B82F6), value: _getPercentage(categories['Accommodation']?['percentage'], 39), title: '', radius: 15),
                              PieChartSectionData(color: const Color(0xFFF59E0B), value: _getPercentage(categories['Food & Dining']?['percentage'], 26), title: '', radius: 15),
                              PieChartSectionData(color: const Color(0xFF8B5CF6), value: _getPercentage(categories['Transport']?['percentage'], 18), title: '', radius: 15),
                              PieChartSectionData(color: const Color(0xFF10B981), value: _getPercentage(categories['Attractions & Activities']?['percentage'], 10), title: '', radius: 15),
                              PieChartSectionData(color: const Color(0xFFF43F5E), value: _getPercentage(categories['Shopping']?['percentage'], 5), title: '', radius: 15),
                              PieChartSectionData(color: const Color(0xFF94A3B8), value: _getPercentage(categories['Others']?['percentage'], 2), title: '', radius: 15),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Total Budget', style: TextStyle(fontSize: 9, color: Color(0xFF94A3B8))),
                            const SizedBox(height: 2),
                            Text(totalBudgetStr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF111111))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        _buildLegendItem(const Color(0xFF3B82F6), 'Accommodation', categories['Accommodation']?['amount'] ?? 'RM 1,680', '(${categories['Accommodation']?['percentage'] ?? 39}%)'),
                        const SizedBox(height: 8),
                        _buildLegendItem(const Color(0xFFF59E0B), 'Food & Dining', categories['Food & Dining']?['amount'] ?? 'RM 1,120', '(${categories['Food & Dining']?['percentage'] ?? 26}%)'),
                        const SizedBox(height: 8),
                        _buildLegendItem(const Color(0xFF8B5CF6), 'Transport', categories['Transport']?['amount'] ?? 'RM 780', '(${categories['Transport']?['percentage'] ?? 18}%)'),
                        const SizedBox(height: 8),
                        _buildLegendItem(const Color(0xFF10B981), 'Attractions', categories['Attractions & Activities']?['amount'] ?? 'RM 420', '(${categories['Attractions & Activities']?['percentage'] ?? 10}%)'),
                        const SizedBox(height: 8),
                        _buildLegendItem(const Color(0xFFF43F5E), 'Shopping', categories['Shopping']?['amount'] ?? 'RM 200', '(${categories['Shopping']?['percentage'] ?? 5}%)'),
                        const SizedBox(height: 8),
                        _buildLegendItem(const Color(0xFF94A3B8), 'Others', categories['Others']?['amount'] ?? 'RM 80', '(${categories['Others']?['percentage'] ?? 2}%)'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emoji_events_outlined, color: Color(0xFF10B981), size: 16),
                    const SizedBox(width: 8),
                    const Text(
                      "You're within budget! Estimated balance: ",
                      style: TextStyle(color: Color(0xFF10B981), fontSize: 11),
                    ),
                    Text(
                      estimatedBalance,
                      style: const TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 24),
        
        const Text(
          'Daily Budget Breakdown',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
        ),
        const SizedBox(height: 12),
        ...dailyBreakdown.entries.map<Widget>((entry) => _buildDailyBudgetRow(entry.key.toString(), entry.value)).toList(),

        const SizedBox(height: 24),
        
        const Text(
          'Expense Details',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            children: [
              _buildExpenseDetailRow(Icons.hotel_outlined, const Color(0xFFEDE9FE), const Color(0xFF8B5CF6), 'Accommodation', categories['Accommodation']?['amount'] ?? 'RM 1,680'),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildExpenseDetailRow(Icons.restaurant_outlined, const Color(0xFFFEF3C7), const Color(0xFFF59E0B), 'Food & Dining', categories['Food & Dining']?['amount'] ?? 'RM 1,120'),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildExpenseDetailRow(Icons.directions_transit_outlined, const Color(0xFFDBEAFE), const Color(0xFF3B82F6), 'Transport', categories['Transport']?['amount'] ?? 'RM 780'),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildExpenseDetailRow(Icons.confirmation_num_outlined, const Color(0xFFD1FAE5), const Color(0xFF10B981), 'Attractions & Activities', categories['Attractions & Activities']?['amount'] ?? 'RM 420'),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildExpenseDetailRow(Icons.shopping_bag_outlined, const Color(0xFFFFE4E6), const Color(0xFFF43F5E), 'Shopping', categories['Shopping']?['amount'] ?? 'RM 200'),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildExpenseDetailRow(Icons.more_horiz, const Color(0xFFF1F5F9), const Color(0xFF64748B), 'Others', categories['Others']?['amount'] ?? 'RM 80'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          '* All amounts are estimated and can vary.',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label, String amount, String percentage) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF334155)), overflow: TextOverflow.ellipsis),
        ),
        Text(amount, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF111111))),
        const SizedBox(width: 4),
        Text(percentage, style: const TextStyle(fontSize: 9, color: Color(0xFF64748B))),
      ],
    );
  }

  Widget _buildDailyBudgetRow(String day, dynamic amountData) {
    bool isExpanded = _expandedBudgetDays.contains(day);
    String totalAmount = '';
    List<dynamic> details = [];

    if (amountData is String) {
      totalAmount = amountData;
    } else if (amountData is Map) {
      totalAmount = amountData['total']?.toString() ?? '';
      details = amountData['details'] ?? [];
    } else {
      totalAmount = amountData.toString();
    }

    return GestureDetector(
      onTap: () {
        if (details.isNotEmpty) {
          setState(() {
            if (isExpanded) {
              _expandedBudgetDays.remove(day);
            } else {
              _expandedBudgetDays.add(day);
            }
          });
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF64748B)),
                    const SizedBox(width: 12),
                    Text(day, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                  ],
                ),
                Row(
                  children: [
                    Text(totalAmount, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF111111))),
                    if (details.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Icon(isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 16, color: const Color(0xFF94A3B8)),
                    ],
                  ],
                ),
              ],
            ),
            if (isExpanded && details.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 12),
              ...details.map((detail) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(detail['category']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    Text(detail['amount']?.toString() ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                  ],
                ),
              )).toList(),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildExpenseDetailRow(IconData icon, Color bgColor, Color iconColor, String title, String amount) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
          ),
          Text(amount, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF111111))),
          const SizedBox(width: 12),
          const Icon(Icons.arrow_forward_ios, size: 12, color: Color(0xFF94A3B8)),
        ],
      ),
    );
  }

  // --- Recommended Tab UI Methods ---

  Widget _buildRecommendedTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recommended for You',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
        ),
        const SizedBox(height: 4),
        const Text(
          'AI picks based on your interests: Food, Shopping, Culture',
          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 16),
        
        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('All', Icons.grid_view),
              const SizedBox(width: 8),
              _buildFilterChip('Attractions', Icons.star_border),
              const SizedBox(width: 8),
              _buildFilterChip('Restaurants', Icons.restaurant_outlined),
              const SizedBox(width: 8),
              _buildFilterChip('Shopping', Icons.shopping_bag_outlined),
              const SizedBox(width: 8),
              _buildFilterChip('Accommodation', Icons.hotel_outlined),
            ],
          ),
        ),
        const SizedBox(height: 24),
        
        // Recommended Accommodations (Dynamic from AI)
        if (_tripDetails?['accommodation_suggestions'] != null)
          _buildRecommendedSection(
            'Recommended Accommodations',
            List<Widget>.from(
              (_tripDetails!['accommodation_suggestions'] as List).map((acc) {
                return _buildRecommendedCard(
                  acc['name'] ?? 'Hotel',
                  acc['type'] ?? 'Accommodation',
                  acc['price_per_night'] ?? '',
                  acc['rating']?.toString() ?? '4.5',
                  acc['image_url'] ?? 'https://picsum.photos/seed/hotel/300/300',
                );
              }),
            ),
          ),
        if (_tripDetails?['accommodation_suggestions'] != null)
          const SizedBox(height: 24),
        
        // Must-Visit Attractions
        _buildRecommendedSection(
          'Must-Visit Attractions',
          [
            _buildRecommendedCard('Gyeongbokgung Palace', 'Historical Palace', 'Day 2 (Morning)', '4.5', 'https://picsum.photos/seed/palace/300/300'),
            _buildRecommendedCard('N Seoul Tower', 'Landmark', 'Day 1 (Afternoon)', '4.7', 'https://picsum.photos/seed/tower/300/300'),
            _buildRecommendedCard('Bukchon Hanok Village', 'Cultural Village', 'Day 2 (Afternoon)', '4.6', 'https://picsum.photos/seed/hanok/300/300'),
          ],
        ),
        const SizedBox(height: 24),
        
        // Recommended Restaurants
        _buildRecommendedSection(
          'Recommended Restaurants',
          [
            _buildRecommendedCard('Gwangjang Market', 'Korean Street Food', 'Day 3 (Morning)', '4.5', 'https://picsum.photos/seed/market/300/300'),
            _buildRecommendedCard('Myeongdong Kyoja', 'Noodles', 'Day 1 (Lunch)', '4.5', 'https://picsum.photos/seed/noodles/300/300'),
            _buildRecommendedCard('Jinokhwa Halmae', 'Korean BBQ', 'Day 4 (Dinner)', '4.7', 'https://picsum.photos/seed/bbq/300/300'),
          ],
        ),
        const SizedBox(height: 24),
        
        // Shopping Spots
        _buildRecommendedSection(
          'Shopping Spots',
          [
            _buildRecommendedCard('Myeongdong', 'Shopping Street', 'Day 1 (Evening)', '4.5', 'https://picsum.photos/seed/shopping/300/300'),
            _buildRecommendedCard('Dongdaemun Design Plaza', 'Shopping Mall', 'Day 4 (Morning)', '4.6', 'https://picsum.photos/seed/ddp/300/300'),
            _buildRecommendedCard('COEX Mall', 'Shopping Mall', 'Day 4 (Afternoon)', '4.5', 'https://picsum.photos/seed/coex/300/300'),
          ],
        ),
        const SizedBox(height: 24),
        
        // Bottom Tip Banner
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFD1FAE5)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.add_circle_outline, color: Color(0xFF10B981), size: 16),
              SizedBox(width: 8),
              Text(
                "Tip: Tap on any item to add it to your itinerary.",
                style: TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildFilterChip(String label, IconData? icon) {
    bool isSelected = _selectedRecommendationCategory == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedRecommendationCategory = label;
        });
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSelected)
            Container(
              width: 4,
              height: 24,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFECFDF5) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 14, color: isSelected ? const Color(0xFF10B981) : const Color(0xFF334155)),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? const Color(0xFF10B981) : const Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendedSection(String title, List<Widget> cards) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
            ),
            const Text(
              'See All',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: cards.map((card) => Padding(padding: const EdgeInsets.only(right: 12.0), child: card)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendedCard(String title, String subtitle, String time, String rating, String imageUrl) {
    return Container(
      width: 140,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                child: Image.network(
                  imageUrl,
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star, color: Color(0xFFFBBF24), size: 12),
                      const SizedBox(width: 4),
                      Text(
                        rating,
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  time,
                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Notes Tab UI Methods ---
  
  Widget _buildNotesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Trip Notes',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                // Collect activities for dropdown
                List<String> activities = [];
                for (var day in _itineraryDays) {
                  if (day['activities'] != null) {
                    for (var act in day['activities']) {
                      if (act['title'] != null) {
                        activities.add(act['title'].toString());
                      }
                    }
                  }
                }
                
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddNoteScreen(
                      tripId: widget.tripId ?? '',
                      availableActivities: activities.toSet().toList(),
                    ),
                  ),
                );
                
                if (result == true) {
                  _loadNotes();
                }
              },
              icon: const Icon(Icons.add, size: 18, color: Colors.white),
              label: const Text('Add Note', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryTeal,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        
        if (_isLoadingNotes)
          const Center(child: Padding(padding: EdgeInsets.all(40.0), child: CircularProgressIndicator()))
        else if (_notes.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(40.0),
              child: Column(
                children: [
                  Icon(Icons.note_alt_outlined, size: 48, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text(
                    'No notes yet',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add reminders, packing lists, or ideas.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _notes.length,
            itemBuilder: (context, index) {
              final note = _notes[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            note['category'] ?? 'General',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                          ),
                        ),
                        if (note['date'] != null)
                          Text(
                            DateFormat('dd MMM yyyy').format(DateTime.parse(note['date'])),
                            style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      note['title'] ?? '',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      note['content'] ?? '',
                      style: const TextStyle(fontSize: 14, color: Color(0xFF475569), height: 1.5),
                    ),
                    if (note['related_to'] != null && note['related_to'].toString().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF94A3B8)),
                          const SizedBox(width: 4),
                          Text(
                            note['related_to'],
                            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ],
                    if (note['photos'] != null && (note['photos'] as List).isNotEmpty) ...[
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: (note['photos'] as List).map<Widget>((photoUrl) {
                            return Container(
                              margin: const EdgeInsets.only(right: 8),
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: DecorationImage(
                                  // For now photoUrl might be a local path because we skip upload
                                  image: FileImage(File(photoUrl)),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ]
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class AttractionImage extends StatefulWidget {
  final String attractionName;

  const AttractionImage({Key? key, required this.attractionName}) : super(key: key);

  @override
  _AttractionImageState createState() => _AttractionImageState();
}

class _AttractionImageState extends State<AttractionImage> {
  String? _photoUrl;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPhoto();
  }

  Future<void> _fetchPhoto() async {
    final url = await PlacesService.fetchPlacePhotoUrl(widget.attractionName);
    if (mounted) {
      setState(() {
        _photoUrl = url;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        width: 60,
        height: 60,
        color: const Color(0xFFE2E8F0),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0F766E)),
          ),
        ),
      );
    }

    if (_photoUrl == null) {
      return Container(
        width: 60,
        height: 60,
        color: const Color(0xFFE2E8F0),
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      );
    }

    return Image.network(
      _photoUrl!,
      width: 60,
      height: 60,
      fit: BoxFit.cover,
      errorBuilder: (ctx, err, stack) => Container(
        width: 60, height: 60, color: const Color(0xFFE2E8F0),
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      ),
    );
  }
}
