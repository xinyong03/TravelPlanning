import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import 'login_screen.dart';
import 'past_trips_screen.dart';
import 'settings_screen.dart';
import 'edit_profile_screen.dart';
import 'my_posts_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _tripsCount = 0;
  int _countriesCount = 0;
  int _citiesCount = 0;
  int _daysTraveled = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final trips = await SupabaseService.getTrips();
      Set<String> uniqueCountries = {};
      Set<String> uniqueCities = {};
      int totalDays = 0;

      for (var trip in trips) {
        final dest = trip['destination']?.toString() ?? '';
        if (dest.isNotEmpty) {
          final parts = dest.split(',');
          if (parts.length > 1) {
            uniqueCities.add(parts.first.trim().toLowerCase());
            uniqueCountries.add(parts.last.trim().toLowerCase());
          } else {
            uniqueCountries.add(dest.trim().toLowerCase());
          }
        }

        final startStr = trip['start_date'];
        final endStr = trip['end_date'];
        if (startStr != null && endStr != null) {
          try {
            final start = DateTime.parse(startStr.toString());
            final end = DateTime.parse(endStr.toString());
            final diff = end.difference(start).inDays + 1;
            if (diff > 0) totalDays += diff;
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() {
          _tripsCount = trips.length;
          _countriesCount = uniqueCountries.length;
          _citiesCount = uniqueCities.length;
          _daysTraveled = totalDays;
        });
      }
    } catch (e) {
      print('Error loading stats: $e');
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final String displayName = user?.userMetadata?['full_name'] ?? user?.email ?? 'Traveler';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Color(0xFF222222), size: 28),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipOval(
                    child: Image.network(
                      user?.userMetadata?['avatar_url'] ?? 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=200&auto=format&fit=crop',
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF111111)),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          user?.email ?? 'sarah.lim@email.com',
                          style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Color(0xFF64748B), size: 20),
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const EditProfileScreen()),
                      );
                      if (result == true) {
                        setState(() {}); // Refresh UI with new profile data
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Travel Stats',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    onPressed: () {},
                    child: const Text(
                      'View All',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCol(Icons.card_travel, const Color(0xFFEFF6FF), const Color(0xFF3B82F6), _tripsCount.toString(), 'Trips'),
                    _buildStatCol(Icons.public, const Color(0xFFECFDF5), const Color(0xFF10B981), _countriesCount.toString(), 'Countries'),
                    _buildStatCol(Icons.domain, const Color(0xFFF5F3FF), const Color(0xFF8B5CF6), _citiesCount.toString(), 'Cities'),
                    _buildStatCol(Icons.pie_chart_outline, const Color(0xFFFFF7ED), const Color(0xFFF59E0B), _daysTraveled.toString(), 'Days Traveled'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // Settings List
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [

                    _buildSettingItem(
                      Icons.photo_library_outlined, 
                      'My Posts', 
                      Colors.orange.shade50, 
                      Colors.orange,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MyPostsScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, color: Color(0xFFF0F0F0)),

                    _buildSettingItem(
                      Icons.history, 
                      'Past Trips', 
                      Colors.teal.shade50, 
                      Colors.teal,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PastTripsScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, color: Color(0xFFF0F0F0)),
                    _buildSettingItem(
                      Icons.notifications_none, 
                      'Notifications', 
                      Colors.amber.shade50, 
                      Colors.amber.shade700
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  foregroundColor: Colors.red,
                ),
                onPressed: () => _signOut(context),
                icon: const Icon(Icons.logout),
                label: const Text('Log Out'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingItem(IconData icon, String title, Color bgColor, Color iconColor, {VoidCallback? onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Color(0xFF222222),
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios, 
        size: 16, 
        color: Color(0xFFC4C4C4)
      ),
      onTap: onTap ?? () {},
    );
  }

  Widget _buildStatCol(IconData icon, Color bgColor, Color iconColor, String count, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(height: 8),
        Text(count, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
      ],
    );
  }
}
