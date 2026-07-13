import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';
import '../services/places_service.dart';

class AddPostScreen extends StatefulWidget {
  final Map<String, dynamic>? postToEdit;
  const AddPostScreen({super.key, this.postToEdit});

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color primaryGreen = const Color(0xFF0F766E);
  final Color borderLight = const Color(0xFFE2E8F0);

  final _destinationController = TextEditingController();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _locationController = TextEditingController();
  final _tipsController = TextEditingController();

  FocusNode? _autoCompleteFocusNode;
  FocusNode? _locationAutoCompleteFocusNode;
  String? _destination;
  String? _location;

  DateTimeRange? _selectedDateRange;
  List<String> _tags = [];
  List<XFile> _photos = [];
  List<String> _existingPhotos = [];
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.postToEdit != null) {
      _destination = widget.postToEdit!['destination'];
      _destinationController.text = _destination ?? '';
      _titleController.text = widget.postToEdit!['title'] ?? '';
      _descController.text = widget.postToEdit!['description'] ?? '';
      _location = widget.postToEdit!['location'];
      _locationController.text = _location ?? '';
      _tipsController.text = widget.postToEdit!['tips'] ?? '';
      if (widget.postToEdit!['tags'] != null) {
         _tags = List<String>.from(widget.postToEdit!['tags']);
      }
      if (widget.postToEdit!['photo_urls'] != null) {
         _existingPhotos = List<String>.from(widget.postToEdit!['photo_urls']);
      }
      if (widget.postToEdit!['travel_start_date'] != null && widget.postToEdit!['travel_end_date'] != null) {
         try {
           _selectedDateRange = DateTimeRange(
             start: DateTime.parse(widget.postToEdit!['travel_start_date']),
             end: DateTime.parse(widget.postToEdit!['travel_end_date'])
           );
         } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _locationController.dispose();
    _tipsController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_photos.length >= 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You can add up to 10 photos.')));
      return;
    }
    final List<XFile> picked = await _picker.pickMultiImage(limit: 10 - _photos.length);
    if (picked.isNotEmpty) {
      setState(() {
        _photos.addAll(picked);
      });
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(primary: primaryGreen),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
    }
  }

  Future<void> _addTag() async {
    String tag = '';
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Tag'),
        content: TextField(
          onChanged: (val) => tag = val,
          decoration: const InputDecoration(hintText: 'e.g. Travel'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (tag.trim().isNotEmpty && !_tags.contains(tag.trim())) {
                setState(() => _tags.add(tag.trim()));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitPost() async {
    if (_destination == null || _destination!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Destination is required')));
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post Title is required')));
      return;
    }
    if (_descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please write a description for the post.')));
      return;
    }
    if (_photos.isEmpty && _existingPhotos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add at least one photo')));
      return;
    }

    setState(() => _isLoading = true);

    List<String> uploadedImageUrls = List.from(_existingPhotos);
    bool hasUploadError = false;
    for (int i = 0; i < _photos.length; i++) {
      final file = File(_photos[i].path);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
      final url = await SupabaseService.uploadPostImage(file, fileName);
      if (url != null) {
        uploadedImageUrls.add(url);
      } else {
        hasUploadError = true;
      }
    }

    if (hasUploadError && uploadedImageUrls.isEmpty) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Failed to upload photos. Please ensure the "post-images" storage bucket exists in Supabase.'),
          duration: Duration(seconds: 4),
        ));
      }
      return;
    }

    final postData = {
      'destination': _destination!.trim(),
      'title': _titleController.text.trim(),
      'description': _descController.text.trim(),
      'photo_urls': uploadedImageUrls,
      'location': _location?.trim().isEmpty ?? true ? null : _location?.trim(),
      'travel_start_date': _selectedDateRange?.start.toIso8601String(),
      'travel_end_date': _selectedDateRange?.end.toIso8601String(),
      'tags': _tags,
      'tips': _tipsController.text.trim().isEmpty ? null : _tipsController.text.trim(),
    };

    final success = widget.postToEdit != null
        ? await SupabaseService.updatePost(widget.postToEdit!['id'], postData)
        : await SupabaseService.createPost(postData);

    if (mounted) setState(() => _isLoading = false);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.postToEdit != null ? 'Post updated successfully!' : 'Post created successfully!')));
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save post. Check database table exists.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: darkText),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.postToEdit != null ? 'Edit Post' : 'Add New Post',
          style: TextStyle(color: darkText, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Share your travel experience',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkText),
                      ),
                      const SizedBox(width: 8),
                      const Text('✨', style: TextStyle(fontSize: 18)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Help other travelers by sharing tips, photos and recommendations.',
                    style: TextStyle(fontSize: 13, color: greyText, height: 1.5),
                  ),
                  const SizedBox(height: 24),

                  _buildLabel('Destination', required: true),
                  Autocomplete<String>(
                    initialValue: TextEditingValue(text: _destination ?? ''),
                    optionsBuilder: (TextEditingValue textEditingValue) async {
                      if (_autoCompleteFocusNode != null && !_autoCompleteFocusNode!.hasFocus) {
                        return const Iterable<String>.empty();
                      }
                      if (textEditingValue.text.isEmpty || textEditingValue.text == _destination) {
                        return const Iterable<String>.empty();
                      }
                      return await PlacesService.fetchPlacePredictions(textEditingValue.text);
                    },
                    onSelected: (String selection) {
                      setState(() {
                        _destination = selection;
                      });
                      FocusScope.of(context).unfocus();
                    },
                    fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                      _autoCompleteFocusNode = focusNode;
                      
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        onEditingComplete: onEditingComplete,
                        style: TextStyle(fontSize: 14, color: darkText),
                        decoration: InputDecoration(
                          hintText: 'Search destination',
                          hintStyle: TextStyle(color: greyText, fontSize: 14),
                          prefixIcon: Icon(Icons.location_on_outlined, color: greyText, size: 20),
                          suffixIcon: Icon(Icons.keyboard_arrow_right, color: greyText, size: 20),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderLight),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderLight),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: primaryGreen),
                          ),
                        ),
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4,
                          borderRadius: BorderRadius.circular(8),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: 200, 
                              maxWidth: MediaQuery.of(context).size.width - 48
                            ),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              itemCount: options.length,
                              itemBuilder: (BuildContext context, int index) {
                                final String option = options.elementAt(index);
                                return InkWell(
                                  onTap: () {
                                    onSelected(option);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(16.0),
                                    decoration: const BoxDecoration(
                                      border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.location_city, size: 18, color: Color(0xFF64748B)),
                                        const SizedBox(width: 12),
                                        Expanded(child: Text(option, style: const TextStyle(fontSize: 14))),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Post Title', required: true),
                  _buildTextField(
                    controller: _titleController,
                    hint: 'Give your post a catchy title...',
                    maxLength: 100,
                  ),
                  const SizedBox(height: 20),

                  // Category is omitted as requested

                  _buildLabel('Description', required: true),
                  _buildTextField(
                    controller: _descController,
                    hint: 'Share your experience, tips, or recommendations...',
                    maxLength: 1000,
                    maxLines: 5,
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Photos', required: true),
                  _buildPhotosGrid(),
                  const SizedBox(height: 8),
                  Text('You can add up to 10 photos', style: TextStyle(fontSize: 12, color: greyText)),
                  const SizedBox(height: 24),

                  _buildLabel('Location', subLabel: '(Optional)'),
                  Autocomplete<String>(
                    initialValue: TextEditingValue(text: _location ?? ''),
                    optionsBuilder: (TextEditingValue textEditingValue) async {
                      if (_locationAutoCompleteFocusNode != null && !_locationAutoCompleteFocusNode!.hasFocus) {
                        return const Iterable<String>.empty();
                      }
                      if (textEditingValue.text.isEmpty || textEditingValue.text == _location) {
                        return const Iterable<String>.empty();
                      }
                      return await PlacesService.fetchPlacePredictions(textEditingValue.text);
                    },
                    onSelected: (String selection) {
                      setState(() {
                        _location = selection;
                      });
                      FocusScope.of(context).unfocus();
                    },
                    fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                      _locationAutoCompleteFocusNode = focusNode;
                      
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        onEditingComplete: onEditingComplete,
                        onChanged: (val) {
                          _location = val;
                        },
                        style: TextStyle(fontSize: 14, color: darkText),
                        decoration: InputDecoration(
                          hintText: 'Seoul, South Korea',
                          hintStyle: TextStyle(color: greyText, fontSize: 14),
                          prefixIcon: Icon(Icons.location_on_outlined, color: greyText, size: 20),
                          suffixIcon: controller.text.isNotEmpty 
                            ? IconButton(
                                icon: Icon(Icons.close, color: greyText, size: 20),
                                onPressed: () {
                                  controller.clear();
                                  setState(() {
                                    _location = null;
                                  });
                                },
                              )
                            : null,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderLight),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderLight),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: primaryGreen),
                          ),
                        ),
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4,
                          borderRadius: BorderRadius.circular(8),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: 200, 
                              maxWidth: MediaQuery.of(context).size.width - 48
                            ),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              itemCount: options.length,
                              itemBuilder: (BuildContext context, int index) {
                                final String option = options.elementAt(index);
                                return InkWell(
                                  onTap: () {
                                    onSelected(option);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(16.0),
                                    decoration: const BoxDecoration(
                                      border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.location_city, size: 18, color: Color(0xFF64748B)),
                                        const SizedBox(width: 12),
                                        Expanded(child: Text(option, style: const TextStyle(fontSize: 14))),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Travel Date', subLabel: '(Optional)'),
                  GestureDetector(
                    onTap: _pickDateRange,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        border: Border.all(color: borderLight),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_outlined, color: greyText, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedDateRange != null 
                                ? '${DateFormat('dd MMM yyyy').format(_selectedDateRange!.start)} – ${DateFormat('dd MMM yyyy').format(_selectedDateRange!.end)}'
                                : 'Select travel dates',
                              style: TextStyle(
                                fontSize: 14, 
                                color: _selectedDateRange != null ? darkText : greyText,
                              ),
                            ),
                          ),
                          if (_selectedDateRange != null)
                            GestureDetector(
                              onTap: () => setState(() => _selectedDateRange = null),
                              child: Icon(Icons.close, color: greyText, size: 20),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  _buildLabel('Tags', subLabel: '(Optional)'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ..._tags.map((tag) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4), // Light green tint
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFDCFCE7)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('# $tag', style: TextStyle(color: primaryGreen, fontSize: 13, fontWeight: FontWeight.w500)),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () => setState(() => _tags.remove(tag)),
                              child: Icon(Icons.close, size: 14, color: primaryGreen),
                            ),
                          ],
                        ),
                      )),
                      GestureDetector(
                        onTap: _addTag,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: borderLight),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(Icons.add, size: 18, color: greyText),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  _buildLabel('Tips for other travelers', subLabel: '(Optional)'),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF5FF), // Light purple bg
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF3E8FF)),
                    ),
                    child: TextField(
                      controller: _tipsController,
                      maxLength: 300,
                      maxLines: 4,
                      style: TextStyle(fontSize: 14, color: darkText),
                      decoration: InputDecoration(
                        hintText: 'Share useful tips or things to know...',
                        hintStyle: TextStyle(color: greyText, fontSize: 14),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                        prefixIcon: Icon(Icons.lightbulb_outline, color: const Color(0xFFA855F7), size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          
          // Sticky Bottom Button
          Container(
            padding: const EdgeInsets.all(24),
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
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitPost,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Next', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotosGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: _photos.length + 1,
      itemBuilder: (context, index) {
        if (index == _photos.length) {
          if (_photos.length >= 10) return const SizedBox.shrink();
          return GestureDetector(
            onTap: _pickPhotos,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                border: Border.all(color: borderLight, style: BorderStyle.none),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CustomPaint(
                painter: DashedRectPainter(color: const Color(0xFFCBD5E1)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add, color: darkText, size: 28),
                    const SizedBox(height: 4),
                    Text('Add More', style: TextStyle(fontSize: 11, color: darkText, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(_photos[index].path),
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: () => setState(() => _photos.removeAt(index)),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 14, color: Colors.black),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLabel(String text, {bool required = false, String? subLabel}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkText)),
          if (required) Text(' *', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red)),
          if (subLabel != null) Text(' $subLabel', style: TextStyle(fontSize: 13, color: greyText)),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    IconData? trailingIcon,
    int? maxLength,
    int maxLines = 1,
    VoidCallback? onTrailingTap,
  }) {
    return TextField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      style: TextStyle(fontSize: 14, color: darkText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: greyText, fontSize: 14),
        counterText: maxLength != null ? null : "",
        prefixIcon: icon != null ? Icon(icon, color: greyText, size: 20) : null,
        suffixIcon: trailingIcon != null 
            ? GestureDetector(
                onTap: onTrailingTap,
                child: Icon(trailingIcon, color: greyText, size: 20),
              ) 
            : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryGreen),
        ),
      ),
    );
  }
}

class DashedRectPainter extends CustomPainter {
  final Color color;
  DashedRectPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    
    // Quick simple dashed rect
    double dashWidth = 5, dashSpace = 5, startX = 0;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      canvas.drawLine(Offset(startX, size.height), Offset(startX + dashWidth, size.height), paint);
      startX += dashWidth + dashSpace;
    }
    double startY = 0;
    while (startY < size.height) {
      canvas.drawLine(Offset(0, startY), Offset(0, startY + dashWidth), paint);
      canvas.drawLine(Offset(size.width, startY), Offset(size.width, startY + dashWidth), paint);
      startY += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
