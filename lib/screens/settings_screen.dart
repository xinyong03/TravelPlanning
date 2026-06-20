import 'package:flutter/material.dart';
import 'travel_preferences_screen.dart';
import 'change_password_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _twoFactorAuth = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF111111),
          ),
        ),
        backgroundColor: const Color(0xFFF7F9FA),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111111)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionHeader('ACCOUNT'),
            _buildCard([
              _buildSettingItem(
                icon: Icons.explore_outlined,
                title: 'Travel Preferences',
                subtitle: 'Coastal, Urban',
              ),
              const Divider(height: 1, color: Color(0xFFF0F0F0)),
              _buildSettingItem(
                icon: Icons.link,
                title: 'Linked Accounts',
              ),
            ]),
            const SizedBox(height: 24),
            
            _buildSectionHeader('SECURITY'),
            _buildCard([
              _buildSettingItem(
                icon: Icons.lock_outline,
                title: 'Change Password',
              ),
              const Divider(height: 1, color: Color(0xFFF0F0F0)),
              _buildSettingItem(
                icon: Icons.security_outlined,
                title: 'Two-Factor Auth',
                trailing: Switch(
                  value: _twoFactorAuth,
                  onChanged: (val) {
                    setState(() {
                      _twoFactorAuth = val;
                    });
                  },
                  activeColor: Colors.white,
                  activeTrackColor: const Color(0xFF0F4C5C), // Dark teal to match design
                ),
              ),
            ]),
            const SizedBox(height: 24),
            
            _buildSectionHeader('NOTIFICATIONS'),
            _buildCard([
              _buildSettingItem(
                icon: Icons.notifications_none,
                title: 'Push Notifications',
              ),
              const Divider(height: 1, color: Color(0xFFF0F0F0)),
              _buildSettingItem(
                icon: Icons.mail_outline,
                title: 'Email Newsletter',
              ),
              const Divider(height: 1, color: Color(0xFFF0F0F0)),
              _buildSettingItem(
                icon: Icons.flight_takeoff,
                title: 'Trip Alerts',
              ),
            ]),
            const SizedBox(height: 32),
            
            _buildDeleteButton(),
            
            const SizedBox(height: 32),
            
            _buildVersionInfo(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: Color(0xFF277383), // Teal color
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          color: Color(0xFFE6F4F1), // Light cyan bg
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF0F4C5C), size: 20), // Dark teal icon
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Color(0xFF222222),
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF555555),
              ),
            )
          : null,
      trailing: trailing ?? const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: () {
        if (title == 'Travel Preferences') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TravelPreferencesScreen()),
          );
        } else if (title == 'Change Password') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ChangePasswordScreen()),
          );
        }
      },
    );
  }

  Widget _buildDeleteButton() {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: const Icon(Icons.delete_outline, color: Color(0xFFD32F2F)),
      label: const Text(
        'Delete Account',
        style: TextStyle(
          color: Color(0xFFD32F2F),
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Color(0xFFFFCDD2)),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        backgroundColor: const Color(0xFFFFF9F9), // Slight red tint
      ),
    );
  }

  Widget _buildVersionInfo() {
    return Column(
      children: const [
        Text(
          'TRAVELNOVA',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: Color(0xFF999999),
          ),
        ),
        SizedBox(height: 4),
        Text(
          'v2.1.0',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFFB0B0B0),
          ),
        ),
      ],
    );
  }
}
