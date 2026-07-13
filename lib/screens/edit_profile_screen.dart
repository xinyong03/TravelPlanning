import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({Key? key}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  
  String? _avatarUrl;
  File? _selectedImage;
  bool _isLoading = false;

  final Color darkText = const Color(0xFF1E293B);
  final Color greyText = const Color(0xFF64748B);
  final Color primaryGreen = const Color(0xFF10B981);
  final Color borderLight = const Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      _usernameController.text = user.userMetadata?['full_name'] ?? '';
      _emailController.text = user.email ?? '';
      _avatarUrl = user.userMetadata?['avatar_url'] ?? 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=200&auto=format&fit=crop';
      setState(() {});
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Not logged in');

      String? newAvatarUrl = _avatarUrl;

      // 1. Upload new image if selected
      if (_selectedImage != null) {
        final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        
        await Supabase.instance.client.storage.from('avatars').upload(
          fileName,
          _selectedImage!,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
        );

        newAvatarUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(fileName);
      }

      // 2. Update auth metadata
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': _usernameController.text.trim(),
            if (newAvatarUrl != null) 'avatar_url': newAvatarUrl,
          },
        ),
      );

      // 3. Update profiles table if it exists
      try {
        await Supabase.instance.client.from('profiles').upsert({
          'id': user.id,
          'full_name': _usernameController.text.trim(),
          if (newAvatarUrl != null) 'avatar_url': newAvatarUrl,
        }, onConflict: 'id');
      } catch (e) {
        // Silently ignore if RLS blocks the profiles table upsert.
        // The user's auth metadata was already updated successfully above.
        debugPrint('Profile table update failed (ignored): $e');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated successfully')));
        Navigator.pop(context, true); // Return true to refresh previous screen
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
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
          'Edit Profile',
          style: TextStyle(color: darkText, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          _isLoading
            ? const Padding(
                padding: EdgeInsets.only(right: 16.0),
                child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
              )
            : TextButton(
                onPressed: _saveProfile,
                child: Text(
                  'Save',
                  style: TextStyle(color: primaryGreen, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFF1F5F9),
                            image: _selectedImage != null
                                ? DecorationImage(image: FileImage(_selectedImage!), fit: BoxFit.cover)
                                : (_avatarUrl != null
                                    ? DecorationImage(image: NetworkImage(_avatarUrl!), fit: BoxFit.cover)
                                    : null),
                          ),
                          child: _selectedImage == null && _avatarUrl == null
                              ? Icon(Icons.person, size: 50, color: greyText)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: primaryGreen,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tap to change photo',
                    style: TextStyle(color: greyText, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            Text(
              'Personal Information',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkText),
            ),
            const SizedBox(height: 16),
            
            _buildTextField(
              label: 'Username',
              controller: _usernameController,
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 16),
            
            _buildTextField(
              label: 'Email Address',
              controller: _emailController,
              icon: Icons.email_outlined,
              readOnly: true, // Typically emails cannot be changed directly without verification
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool readOnly = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: greyText),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: greyText),
              ),
            ],
          ),
          TextField(
            controller: controller,
            readOnly: readOnly,
            style: TextStyle(
              fontSize: 14, 
              fontWeight: FontWeight.w600, 
              color: readOnly ? greyText : darkText
            ),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.only(top: 8, bottom: 4),
              border: InputBorder.none,
            ),
          ),
        ],
      ),
    );
  }
}
