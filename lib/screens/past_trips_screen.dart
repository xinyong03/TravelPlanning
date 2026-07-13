import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/places_service.dart';
import 'itinerary_screen.dart';

class PastTripsScreen extends StatefulWidget {
  const PastTripsScreen({super.key});

  @override
  State<PastTripsScreen> createState() => _PastTripsScreenState();
}

class _PastTripsScreenState extends State<PastTripsScreen> {
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color borderLight = const Color(0xFFF1F5F9);

  List<Map<String, dynamic>> _pastTrips = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPastTrips();
  }

  Future<void> _loadPastTrips() async {
    try {
      final trips = await SupabaseService.getTrips();
      final now = DateTime.now();
      
      final pastTrips = trips.where((trip) {
        if (trip['end_date'] != null) {
          try {
            final endDate = DateTime.parse(trip['end_date'].toString());
            // It's a past trip if the end date is strictly before today
            return endDate.isBefore(DateTime(now.year, now.month, now.day));
          } catch (_) {
            return false;
          }
        }
        return false; // Cannot determine if it's past without a date
      }).toList();

      // Auto-migrate old unsplash placeholders to real Google Places photos
      bool needsSetState = false;
      for (var i = 0; i < pastTrips.length; i++) {
        final trip = pastTrips[i];
        if (trip['image_url'] != null && trip['image_url'].toString().contains('unsplash.com/photo-1517154421773')) {
          final dest = trip['destination'];
          if (dest != null && dest.toString().isNotEmpty) {
            final newUrl = await PlacesService.fetchPlacePhotoUrl(dest.toString());
            if (newUrl != null) {
              await SupabaseService.updateTripImage(trip['id'], newUrl);
              pastTrips[i]['image_url'] = newUrl;
              needsSetState = true;
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _pastTrips = pastTrips;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading past trips: $e')),
        );
      }
    }
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Past Trips',
          style: TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F766E)))
          : _pastTrips.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text('No past trips yet.', style: TextStyle(color: greyText, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _pastTrips.length,
                  itemBuilder: (context, index) {
                    final trip = _pastTrips[index];
                    return _buildTripCard(trip);
                  },
                ),
    );
  }

  Widget _buildTripCard(Map<String, dynamic> trip) {
    final title = trip['title'] ?? trip['destination'] ?? 'Trip';
    final location = trip['destination'] ?? '';
    final imageUrl = trip['image_url'] ?? trip['image'] ??
        'https://images.unsplash.com/photo-1517154421773-0529f29ea451?q=80&w=600&auto=format&fit=crop';
    
    String dates = 'Dates not added';
    if (trip['start_date'] != null && trip['end_date'] != null) {
      try {
        final start = DateTime.parse(trip['start_date'].toString());
        final end = DateTime.parse(trip['end_date'].toString());
        dates = '${start.day} ${_monthName(start.month)} – ${end.day} ${_monthName(end.month)} ${end.year}';
      } catch (_) {
        dates = trip['dates'] ?? 'Dates not added';
      }
    } else if (trip['dates'] != null) {
      dates = trip['dates'];
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ItineraryScreen(
                  title: title,
                  location: location,
                  dates: dates,
                  imageUrl: imageUrl,
                  aiGeneratedItinerary: trip['ai_itinerary'] ?? '',
                  tripId: trip['id'].toString(),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imageUrl,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: darkText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (location.isNotEmpty && location != title)
                        Padding(
                          padding: const EdgeInsets.only(top: 2.0),
                          child: Text(
                            location,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: greyText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        dates,
                        style: TextStyle(
                          fontSize: 12,
                          color: greyText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Completed',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.keyboard_arrow_right, color: darkText, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
