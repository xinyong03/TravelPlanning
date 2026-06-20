import 'package:flutter/material.dart';

class PastTripsScreen extends StatefulWidget {
  const PastTripsScreen({super.key});

  @override
  State<PastTripsScreen> createState() => _PastTripsScreenState();
}

class _PastTripsScreenState extends State<PastTripsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color greenAccent = const Color(0xFF10B981);
  final Color borderLight = const Color(0xFFF1F5F9);

  final List<Map<String, dynamic>> _trips = [
    {
      'destination': 'Seoul, South Korea',
      'dates': '20 Jun – 24 Jun 2025',
      'duration': '5 Days 4 Nights',
      'status': 'Upcoming',
      'imageUrl': 'https://images.unsplash.com/photo-1517154421773-0529f29ea451?q=80&w=600&auto=format&fit=crop',
    },
    {
      'destination': 'Tokyo, Japan',
      'dates': '10 Apr – 15 Apr 2025',
      'duration': '6 Days 5 Nights',
      'status': 'Completed',
      'imageUrl': 'https://images.unsplash.com/photo-1503899036084-c55cdd92da26?q=80&w=600&auto=format&fit=crop',
    },
    {
      'destination': 'Bangkok, Thailand',
      'dates': '5 Jan – 9 Jan 2025',
      'duration': '5 Days 4 Nights',
      'status': 'Completed',
      'imageUrl': 'https://images.unsplash.com/photo-1504214208698-ea1916a2195a?q=80&w=600&auto=format&fit=crop',
    },
    {
      'destination': 'Bali, Indonesia',
      'dates': '12 Oct – 16 Oct 2024',
      'duration': '5 Days 4 Nights',
      'status': 'Completed',
      'imageUrl': 'https://images.unsplash.com/photo-1537996194471-e657df975ab4?q=80&w=600&auto=format&fit=crop',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
          'Trips',
          style: TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: greenAccent,
          unselectedLabelColor: greyText,
          indicatorColor: greenAccent,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Completed'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTripsList('Upcoming'), // Just showing all in upcoming to match your screenshot
          _buildTripsList('Completed'),
          _buildTripsList('Cancelled'),
        ],
      ),
    );
  }

  Widget _buildTripsList(String filterStatus) {
    // Note: To match the exact screenshot where "Upcoming" tab shows a mix, 
    // we'll just display all for now if filterStatus is Upcoming, 
    // otherwise we filter. You can change this logic as needed.
    final displayedTrips = filterStatus == 'Upcoming' 
        ? _trips 
        : _trips.where((t) => t['status'] == filterStatus).toList();

    if (displayedTrips.isEmpty) {
      return Center(
        child: Text('No $filterStatus trips.', style: TextStyle(color: greyText)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: displayedTrips.length,
      itemBuilder: (context, index) {
        final trip = displayedTrips[index];
        return _buildTripCard(trip);
      },
    );
  }

  Widget _buildTripCard(Map<String, dynamic> trip) {
    final bool isUpcoming = trip['status'] == 'Upcoming';
    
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
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    trip['imageUrl'],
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
                        trip['destination'],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        trip['dates'],
                        style: TextStyle(
                          fontSize: 12,
                          color: greyText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        trip['duration'],
                        style: TextStyle(
                          fontSize: 12,
                          color: greyText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          trip['status'],
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isUpcoming ? greenAccent : const Color(0xFF475569),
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
