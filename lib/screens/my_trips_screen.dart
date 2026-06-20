import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'create_trip_screen.dart';
import 'itinerary_screen.dart';

class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  List<Map<String, dynamic>> _trips = [];
  bool _isLoading = true;
  bool _isEditMode = false;
  Set<String> _selectedTripIds = {};

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    setState(() => _isLoading = true);
    try {
      final trips = await SupabaseService.getTrips();
      if (mounted) {
        setState(() {
          _trips = trips;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading trips: $e'), duration: const Duration(seconds: 10)),
        );
      }
    }
  }

  Future<void> _navigateAndCreateTrip() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateTripScreen()),
    );

    // If the trip was saved to Supabase successfully, add it to the top of the list
    if (result != null && result is Map<String, dynamic>) {
      setState(() {
        _trips.insert(0, result);
      });
    }
  }

  Future<void> _deleteSelectedTrips() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Trips'),
        content: Text('Are you sure you want to delete ${_selectedTripIds.length} trip(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    for (String id in _selectedTripIds) {
      await SupabaseService.deleteTrip(id);
    }
    setState(() {
      _isEditMode = false;
      _selectedTripIds.clear();
    });
    await _loadTrips();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F4F7),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'My Trips',
          style: TextStyle(
            color: Color(0xFF2B3A4A),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(_isEditMode ? Icons.check : Icons.edit, color: const Color(0xFF2B3A4A)),
            onPressed: () {
              setState(() {
                _isEditMode = !_isEditMode;
                _selectedTripIds.clear();
              });
            },
            tooltip: _isEditMode ? 'Done' : 'Edit',
          ),
          if (_isEditMode && _selectedTripIds.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _deleteSelectedTrips,
              tooltip: 'Delete Selected',
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F766E)))
            : _trips.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.card_travel, size: 64, color: Color(0xFFCBD5E1)),
                        const SizedBox(height: 16),
                        const Text(
                          'No trips yet!',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tap + to create your first AI trip.',
                          style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: GridView.builder(
                      itemCount: _trips.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16.0,
                        mainAxisSpacing: 16.0,
                        childAspectRatio: 0.85,
                      ),
                      itemBuilder: (context, index) {
                        final trip = _trips[index];
                        final tripId = trip['id'].toString();
                        final title = trip['title'] ?? trip['destination'] ?? 'Trip';
                        final location = trip['destination'] ?? '';
                        final image = trip['image_url'] ?? trip['image'] ??
                            'https://images.unsplash.com/photo-1517154421773-0529f29ea451?q=80&w=600&auto=format&fit=crop';
                        final aiItinerary = trip['ai_itinerary'] ?? trip['aiItinerary'];

                        // Format dates
                        String dates = 'Dates not added';
                        if (trip['start_date'] != null && trip['end_date'] != null) {
                          try {
                            final start = DateTime.parse(trip['start_date'].toString());
                            final end = DateTime.parse(trip['end_date'].toString());
                            dates = '${start.day} ${_monthName(start.month)} – ${end.day} ${_monthName(end.month)}';
                          } catch (_) {
                            dates = trip['dates'] ?? 'Dates not added';
                          }
                        } else if (trip['dates'] != null) {
                          dates = trip['dates'];
                        }

                        final isSelected = _selectedTripIds.contains(tripId);

                        return InkWell(
                          onTap: () {
                            if (_isEditMode) {
                              setState(() {
                                if (isSelected) {
                                  _selectedTripIds.remove(tripId);
                                } else {
                                  _selectedTripIds.add(tripId);
                                }
                              });
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ItineraryScreen(
                                    title: title,
                                    location: location,
                                    dates: dates,
                                    imageUrl: image,
                                    aiGeneratedItinerary: aiItinerary,
                                    tripId: tripId,
                                  ),
                                ),
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  border: isSelected
                                      ? Border.all(color: Colors.red, width: 3)
                                      : null,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: _buildTripCard(
                                  title: title,
                                  location: location,
                                  dates: dates,
                                  imageUrl: image,
                                ),
                              ),
                              if (_isEditMode)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected ? Colors.white : Colors.black26,
                                    ),
                                    child: Icon(
                                      isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                                      color: isSelected ? Colors.red : Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateAndCreateTrip,
        backgroundColor: const Color(0xFF0F766E),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  Widget _buildTripCard({
    required String title,
    required String location,
    required String dates,
    required String imageUrl,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: NetworkImage(imageUrl),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.4),
              Colors.black.withOpacity(0.2),
              Colors.black.withOpacity(0.6),
            ],
          ),
        ),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              location,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              dates,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
