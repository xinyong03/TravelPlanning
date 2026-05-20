import 'package:flutter/material.dart';

class PastTrip {
  final String destination;
  final String dates;
  final String year;
  final String imageUrl;

  PastTrip({
    required this.destination,
    required this.dates,
    required this.year,
    required this.imageUrl,
  });
}

class PastTripsScreen extends StatelessWidget {
  PastTripsScreen({Key? key}) : super(key: key);

  final List<PastTrip> pastTrips = [
    PastTrip(
      destination: 'Bali',
      dates: '14-25',
      year: 'Aug 2020',
      imageUrl: 'https://images.unsplash.com/photo-1537996194471-e657df975ab4?q=80&w=600&auto=format&fit=crop',
    ),
    PastTrip(
      destination: 'Tokyo',
      dates: '14-25',
      year: 'Dec 2022',
      imageUrl: 'https://images.unsplash.com/photo-1503899036084-c55cdd92da26?q=80&w=600&auto=format&fit=crop',
    ),
    PastTrip(
      destination: 'New York',
      dates: '14-23',
      year: 'Mar 2023',
      imageUrl: 'https://images.unsplash.com/photo-1496442226666-8d4d0e62e6e9?q=80&w=600&auto=format&fit=crop',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9), // Light background to match screenshot
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF2B2B2B), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Past Trips',
          style: TextStyle(
            color: Color(0xFF2B2B2B),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: GridView.builder(
            padding: const EdgeInsets.only(top: 16, bottom: 32),
            itemCount: pastTrips.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.85, // Adjust to match card proportions
            ),
            itemBuilder: (context, index) {
              final trip = pastTrips[index];
              return _buildTripCard(trip);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTripCard(PastTrip trip) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        image: DecorationImage(
          image: NetworkImage(trip.imageUrl),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        // Gradient overlay to make text readable
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.4),
              Colors.black.withOpacity(0.1),
              Colors.black.withOpacity(0.6),
            ],
          ),
        ),
        padding: const EdgeInsets.all(16.0),
        child: Stack(
          children: [
            // Text Content
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text(
                  trip.destination,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  trip.dates,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  trip.year,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            // White Arrow Icon
            const Positioned(
              top: 0,
              right: 0,
              child: Icon(
                Icons.shortcut, // Similar to the curved arrow in screenshot
                color: Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
