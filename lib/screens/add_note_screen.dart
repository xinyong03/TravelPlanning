import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'dart:io';

import '../services/supabase_service.dart';

class AddNoteScreen extends StatefulWidget {
  final String tripId;
  final List<String> availableActivities; // Passed from itinerary_screen for the dropdown

  const AddNoteScreen({
    Key? key,
    required this.tripId,
    this.availableActivities = const [],
  }) : super(key: key);

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _showBanner = true;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  
  String _selectedCategory = 'General';
  final List<Map<String, dynamic>> _categories = [
    {'name': 'General', 'icon': Icons.description_outlined},
    {'name': 'Reminder', 'icon': Icons.notifications_none},
    {'name': 'Transport', 'icon': Icons.flight_takeoff},
    {'name': 'Accommodation', 'icon': Icons.hotel_outlined},
    {'name': 'Budget', 'icon': Icons.account_balance_wallet_outlined},
    {'name': 'Other', 'icon': Icons.more_horiz},
  ];

  String? _selectedRelatedActivity;
  DateTime? _selectedDate;
  
  final List<File> _selectedPhotos = [];
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    if (_selectedPhotos.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can add up to 5 photos.')),
      );
      return;
    }

    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _selectedPhotos.add(File(image.path));
        });
      }
    } catch (e) {
      print('Error picking image: $e');
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _selectedPhotos.removeAt(index);
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0F766E), // Header background color
              onPrimary: Colors.white, // Header text color
              onSurface: Color(0xFF111111), // Body text color
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveNote() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Create list of local photo paths (simulate upload for now)
      List<String> photoPaths = _selectedPhotos.map((f) => f.path).toList();

      final result = await SupabaseService.addTripNote(
        tripId: widget.tripId,
        title: _titleController.text.trim(),
        category: _selectedCategory,
        content: _contentController.text.trim(),
        relatedTo: _selectedRelatedActivity,
        date: _selectedDate?.toIso8601String(),
        photos: photoPaths,
      );

      if (result != null) {
        if (mounted) {
          Navigator.pop(context, true); // Return true to indicate success
        }
      } else {
        throw Exception('Failed to save note');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error saving note. Please try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tealColor = const Color(0xFF0F766E);
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111111)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add New Note',
          style: TextStyle(color: Color(0xFF111111), fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveNote,
            child: Text(
              'Save',
              style: TextStyle(
                color: _isLoading ? Colors.grey : tealColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: tealColor))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Banner
                  if (_showBanner)
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFD1FAE5)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.edit_note, color: tealColor, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add a note for your trip',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: tealColor,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Keep important information, reminders, or ideas in one place.',
                                  style: TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _showBanner = false),
                            child: const Icon(Icons.close, color: Color(0xFF64748B), size: 18),
                          ),
                        ],
                      ),
                    ),

                  // Note Title
                  RichText(
                    text: const TextSpan(
                      text: 'Note Title ',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF111111)),
                      children: [TextSpan(text: '*', style: TextStyle(color: Colors.red))],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _titleController,
                    maxLength: 100,
                    decoration: InputDecoration(
                      hintText: 'Enter note title',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: tealColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a title' : null,
                  ),
                  const SizedBox(height: 20),

                  // Category
                  const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF111111))),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: _categories.map((cat) {
                      final isSelected = _selectedCategory == cat['name'];
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = cat['name']),
                        child: Container(
                          width: (MediaQuery.of(context).size.width - 40 - (12 * 2)) / 3, // 3 items per row
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFFECFDF5) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? tealColor : const Color(0xFFE2E8F0),
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                cat['icon'],
                                color: isSelected ? tealColor : const Color(0xFF64748B),
                                size: 20,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                cat['name'],
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? tealColor : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Note Content
                  RichText(
                    text: const TextSpan(
                      text: 'Note Content ',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF111111)),
                      children: [TextSpan(text: '*', style: TextStyle(color: Colors.red))],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _contentController,
                    maxLength: 2000,
                    maxLines: 6,
                    decoration: InputDecoration(
                      hintText: 'Write your note here...',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: tealColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    ),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Please enter note content' : null,
                  ),
                  const SizedBox(height: 20),

                  // Related to
                  RichText(
                    text: const TextSpan(
                      text: 'Related to ',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF111111)),
                      children: [TextSpan(text: '(Optional)', style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.normal))],
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedRelatedActivity,
                    icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.location_on_outlined, color: Color(0xFF64748B), size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: tealColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    items: widget.availableActivities.isEmpty 
                      ? [const DropdownMenuItem(value: null, child: Text('No activities available', style: TextStyle(color: Color(0xFF94A3B8))))]
                      : widget.availableActivities.map((activity) {
                          return DropdownMenuItem(
                            value: activity,
                            child: Text(
                              activity.length > 30 ? '${activity.substring(0, 30)}...' : activity,
                              style: const TextStyle(fontSize: 14, color: Color(0xFF111111)),
                            ),
                          );
                        }).toList(),
                    onChanged: widget.availableActivities.isEmpty ? null : (val) {
                      setState(() {
                        _selectedRelatedActivity = val;
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Date
                  RichText(
                    text: const TextSpan(
                      text: 'Date ',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF111111)),
                      children: [TextSpan(text: '(Optional)', style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.normal))],
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, color: Color(0xFF64748B), size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedDate == null ? 'Select date' : DateFormat('dd MMM yyyy').format(_selectedDate!),
                              style: TextStyle(
                                fontSize: 14,
                                color: _selectedDate == null ? const Color(0xFF94A3B8) : const Color(0xFF111111),
                              ),
                            ),
                          ),
                          if (_selectedDate != null)
                            GestureDetector(
                              onTap: () => setState(() => _selectedDate = null),
                              child: const Icon(Icons.close, color: Color(0xFF64748B), size: 18),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Add Photos
                  RichText(
                    text: const TextSpan(
                      text: 'Add Photos ',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF111111)),
                      children: [TextSpan(text: '(Optional)', style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.normal))],
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('Attach photos to your note', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...List.generate(_selectedPhotos.length, (index) {
                          return Container(
                            margin: const EdgeInsets.only(right: 12),
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              image: DecorationImage(
                                image: FileImage(_selectedPhotos[index]),
                                fit: BoxFit.cover,
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => _removePhoto(index),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, size: 14, color: Color(0xFF111111)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        if (_selectedPhotos.length < 5)
                          GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0), style: BorderStyle.solid),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add, color: Color(0xFF94A3B8)),
                                  SizedBox(height: 4),
                                  Text('Add Photo', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('You can add up to 5 photos', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                  
                  const SizedBox(height: 40),
                  
                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveNote,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tealColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Note', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Cancel Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: TextStyle(color: tealColor, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
