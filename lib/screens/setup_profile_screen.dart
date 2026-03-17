import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/profile_provider.dart';
import 'home_screen.dart';

class SetupProfileScreen extends StatelessWidget {
  final UserModel currentUser;

  const SetupProfileScreen({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProfileProvider(currentUser: currentUser),
      child: const _SetupProfileContent(),
    );
  }
}

class _SetupProfileContent extends StatefulWidget {
  const _SetupProfileContent();

  @override
  State<_SetupProfileContent> createState() => _SetupProfileContentState();
}

class _SetupProfileContentState extends State<_SetupProfileContent> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ProfileProvider provider) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 600);
    if (picked != null) {
      provider.setPickedImage(File(picked.path));
    }
  }

  Future<void> _finishSetup(ProfileProvider provider) async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final success = await provider.saveProfile(
        name: _nameController.text.trim(),
        bio: _bioController.text.trim(),
      );
      if (success && mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Complete Your Profile',
                  style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tell us a bit about yourself to get started',
                  style: GoogleFonts.poppins(fontSize: 14, color: Theme.of(context).colorScheme.onBackground.withOpacity(0.54)),
                ),
                const SizedBox(height: 48),

                // Image Picker
                GestureDetector(
                  onTap: () => _pickImage(provider),
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF6C63FF), width: 3),
                          boxShadow: [BoxShadow(color: const Color(0xFF6C63FF).withOpacity(0.2), blurRadius: 15, spreadRadius: 2)],
                        ),
                        child: ClipOval(
                          child: provider.pickedImage != null
                              ? Image.file(provider.pickedImage!, fit: BoxFit.cover, width: 120, height: 120)
                              : Container(
                                  color: Theme.of(context).colorScheme.surface,
                                  child: Icon(Icons.person, size: 60, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
                                ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(color: Color(0xFF6C63FF), shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // Nickname Field
                _buildTextField(
                  controller: _nameController,
                  label: 'Nickname',
                  hint: 'Choose a unique nickname',
                  icon: Icons.alternate_email_rounded,
                  validator: (v) => v != null && v.trim().isNotEmpty ? null : 'Nickname is required',
                ),
                const SizedBox(height: 20),

                // Bio Field
                _buildTextField(
                  controller: _bioController,
                  label: 'Bio',
                  hint: 'Web developer & coffee lover...',
                  icon: Icons.info_outline,
                  maxLines: 3,
                ),
                const SizedBox(height: 48),

                // Finish Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: provider.isSaving ? null : () => _finishSetup(provider),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 8,
                      shadowColor: const Color(0xFF6C63FF).withOpacity(0.5),
                    ),
                    child: provider.isSaving
                        ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        : Text(
                            'Finish & Start Chatting',
                            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24), fontSize: 15),
            prefixIcon: Icon(icon, color: const Color(0xFF6C63FF), size: 22),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 1.5),
            ),
            errorStyle: const TextStyle(color: Colors.redAccent),
          ),
        ),
      ],
    );
  }
}
