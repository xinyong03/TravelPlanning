import 'package:flutter/material.dart';
import '../models/attraction.dart';
import '../services/places_service.dart';

class AttractionsScreen extends StatefulWidget {
  final String destination;
  final List<String> interests;
  final List<Attraction>? preloadedAttractions;

  const AttractionsScreen({
    super.key,
    required this.destination,
    required this.interests,
    this.preloadedAttractions,
  });

  @override
  State<AttractionsScreen> createState() => _AttractionsScreenState();
}

class _AttractionsScreenState extends State<AttractionsScreen> {
  final Color primaryTeal = const Color(0xFF0F766E);
  final Color lightTeal = const Color(0xFFF0FDFA);
  
  bool _isLoading = true;
  List<Attraction> _allAttractions = [];

  @override
  void initState() {
    super.initState();
    _fetchOrLoadAttractions();
  }

  Future<void> _fetchOrLoadAttractions() async {
    if (widget.preloadedAttractions != null && widget.preloadedAttractions!.isNotEmpty) {
      setState(() {
        _allAttractions = widget.preloadedAttractions!;
        _isLoading = false;
      });
      return;
    }

    // Fetch from Google Places API
    final fetched = await PlacesService.fetchAttractionsByPreferences(
      widget.destination, 
      widget.interests,
    );

    setState(() {
      _allAttractions = fetched;
      _isLoading = false;
    });
  }

  void _toggleSelection(Attraction attraction) {
    setState(() {
      attraction.isSelected = !attraction.isSelected;
    });
  }

  @override
  Widget build(BuildContext context) {
    int mustVisitCount = _allAttractions.where((a) => a.category == 'Must Visit' && a.isSelected).length;
    int interestedCount = _allAttractions.where((a) => a.category == 'Interested' && a.isSelected).length;
    int optionalCount = _allAttractions.where((a) => a.category == 'Optional' && a.isSelected).length;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context, _allAttractions),
        ),
        title: Column(
          children: [
            const Text(
              'Select Attractions',
              style: TextStyle(color: Color(0xFF0F172A), fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            const Text(
              "Choose the attractions you'd love to include.",
              style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator(color: primaryTeal))
        : Column(
            children: [
              _buildAIBanner(),
              Expanded(
                child: _buildScrollableContent(),
              ),
              _buildBottomSummary(mustVisitCount, interestedCount, optionalCount),
            ],
          ),
    );
  }

  Widget _buildAIBanner() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: lightTeal,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCCFBF1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome, color: primaryTeal, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Not sure where to start?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                Text(
                  "We've selected popular attractions in ${widget.destination} based on your interests.",
                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () {
               setState(() {
                 for (var a in _allAttractions) {
                   if (a.category == 'Must Visit') a.isSelected = true;
                   if (a.category == 'Interested') a.isSelected = true;
                 }
               });
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryTeal,
              side: BorderSide(color: primaryTeal),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
            ),
            child: const Text('AI Recommend', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollableContent() {
    final mustVisit = _allAttractions.where((a) => a.category == 'Must Visit').toList();
    final interested = _allAttractions.where((a) => a.category == 'Interested').toList();
    final optional = _allAttractions.where((a) => a.category == 'Optional').toList();

    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TabBar(
            labelColor: primaryTeal,
            unselectedLabelColor: const Color(0xFF64748B),
            indicatorColor: primaryTeal,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            tabs: [
              Tab(text: 'Must Visit (${mustVisit.length})'),
              Tab(text: 'Interested (${interested.length})'),
              Tab(text: 'Optional (${optional.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildAttractionList(
                  mustVisit, 
                  'These are the places you definitely want to include in your itinerary.'
                ),
                _buildAttractionList(
                  interested, 
                  "Places you are also interested in (We'll try to include)"
                ),
                _buildAttractionList(
                  optional, 
                  'Optional places (Include if time and budget allow)'
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttractionList(List<Attraction> list, String description) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            description,
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ),
        ...list.map((attraction) => _buildAttractionCard(attraction)),
      ],
    );
  }

  Widget _buildAttractionCard(Attraction attraction) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.01),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _toggleSelection(attraction),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Image
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: attraction.photoUrl != null
                      ? Image.network(
                          attraction.photoUrl!,
                          width: 70,
                          height: 70,
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stack) => Container(
                            width: 70, height: 70, color: const Color(0xFFF1F5F9),
                            child: const Icon(Icons.image_not_supported, color: Color(0xFF94A3B8)),
                          ),
                        )
                      : Container(
                          width: 70, height: 70, color: const Color(0xFFF1F5F9),
                          child: const Icon(Icons.place, color: Color(0xFF94A3B8)),
                        ),
                ),
                const SizedBox(width: 16),
                
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        attraction.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        attraction.types,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF3B82F6), fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        attraction.shortAddress,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                
                // Checkbox
                const SizedBox(width: 12),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: attraction.isSelected ? primaryTeal : Colors.white,
                    border: Border.all(color: attraction.isSelected ? primaryTeal : const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: attraction.isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 16)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSummary(int mustVisit, int interested, int optional) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildSummaryItem(Icons.account_balance, 'Must Visit', mustVisit),
              Container(width: 1, height: 30, color: const Color(0xFFE2E8F0)),
              _buildSummaryItem(Icons.person_add_alt_1, 'Interested', interested),
              Container(width: 1, height: 30, color: const Color(0xFFE2E8F0)),
              _buildSummaryItem(Icons.person_outline, 'Optional', optional),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context, _allAttractions);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryTeal,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                'Confirm Selection',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(IconData icon, String label, int count) {
    return Row(
      children: [
        Icon(icon, size: 16, color: primaryTeal),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
            Text('$count places', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
          ],
        ),
      ],
    );
  }
}
