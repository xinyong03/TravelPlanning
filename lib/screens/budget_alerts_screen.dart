import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BudgetAlertsScreen extends StatefulWidget {
  const BudgetAlertsScreen({super.key});

  @override
  State<BudgetAlertsScreen> createState() => _BudgetAlertsScreenState();
}

class _BudgetAlertsScreenState extends State<BudgetAlertsScreen> {
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color greenAccent = const Color(0xFF10B981);
  final Color borderLight = const Color(0xFFE2E8F0);

  bool _notify80Percent = true;
  bool _notifyExceeded = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notify80Percent = prefs.getBool('notify_80_percent') ?? true;
      _notifyExceeded = prefs.getBool('notify_exceeded') ?? true;
    });
  }

  Future<void> _savePrefs(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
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
          'Budget Alerts',
          style: TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Notification Preferences',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderLight, width: 1),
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
                  SwitchListTile(
                    activeColor: greenAccent,
                    title: Text(
                      'Notify at 80% budget',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: darkText),
                    ),
                    subtitle: Text(
                      'Get an alert when you reach 80% of your budget.',
                      style: TextStyle(fontSize: 12, color: greyText),
                    ),
                    value: _notify80Percent,
                    onChanged: (bool value) {
                      setState(() {
                        _notify80Percent = value;
                      });
                      _savePrefs('notify_80_percent', value);
                    },
                  ),
                  Divider(height: 1, color: borderLight),
                  SwitchListTile(
                    activeColor: greenAccent,
                    title: Text(
                      'Notify on budget exceeded',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: darkText),
                    ),
                    subtitle: Text(
                      'Get an alert when you overspend your budget.',
                      style: TextStyle(fontSize: 12, color: greyText),
                    ),
                    value: _notifyExceeded,
                    onChanged: (bool value) {
                      setState(() {
                        _notifyExceeded = value;
                      });
                      _savePrefs('notify_exceeded', value);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
