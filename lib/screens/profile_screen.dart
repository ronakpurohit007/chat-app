// lib/screens/profile_screen.dart

import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_model.dart';
import '../widgets/avatar_widget.dart';
import '../providers/profile_provider.dart';
import '../services/auth_service.dart';
import '../providers/home_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/glass_card.dart';
import 'login_screen.dart';
import 'media_gallery_screen.dart';
import '../widgets/media_viewer_screens.dart';

class ProfileScreen extends StatelessWidget {
  final UserModel currentUser;

  const ProfileScreen({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(create: (_) => ProfileProvider(currentUser: currentUser), child: const _ProfileContent());
  }
}

class _ProfileContent extends StatefulWidget {
  const _ProfileContent();

  @override
  State<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends State<_ProfileContent> {
  late TextEditingController _nameController;
  late TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProfileProvider>();
    _nameController = TextEditingController(text: provider.currentUser.name);
    _bioController = TextEditingController(text: provider.currentUser.bio);
  }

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

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new, color: Theme.of(context).colorScheme.onSurface, size: 18),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text('Profile', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 20)),
            actions: [
              TextButton(
                onPressed:
                    provider.isSaving
                        ? null
                        : () async {
                          try {
                            final success = await provider.saveProfile(name: _nameController.text.trim(), bio: _bioController.text.trim());
                            if (success && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Profile updated!', style: GoogleFonts.poppins(color: Colors.white)),
                                  backgroundColor: const Color(0xFF6C63FF),
                                ),
                              );
                              Navigator.pop(context, true);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e', style: GoogleFonts.poppins(color: Colors.white)),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          }
                        },
                child:
                    provider.isSaving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text('Save', style: GoogleFonts.poppins(color: const Color(0xFF6C63FF), fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ],
          ),
          body: Container(
            color: Provider.of<ThemeProvider>(context).isDarkMode
                ? Colors.black
                : ThemeProvider.kGray1,
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + kToolbarHeight + 16, left: 20, right: 20, bottom: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 16),
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          GestureDetector(
                            onTap: () {
                              final photo = provider.currentUser.photoUrl;
                              if (photo.isNotEmpty) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => FullScreenImageViewer(imageUrl: photo, title: provider.currentUser.name),
                                  ),
                                );
                              }
                            },
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFF6C63FF).withOpacity(0.5), width: 4),
                                boxShadow: [BoxShadow(color: const Color(0xFF6C63FF).withOpacity(0.15), blurRadius: 20, spreadRadius: 5)],
                              ),
                              child: ClipOval(
                                child:
                                    provider.pickedImage != null
                                        ? Image.file(provider.pickedImage!, fit: BoxFit.cover, width: 120, height: 120)
                                        : Hero(
                                          tag: 'profile_avatar',
                                          child: AvatarWidget(name: provider.currentUser.name, photoUrl: provider.currentUser.photoUrl, size: 120),
                                        ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _pickImage(provider),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(color: Color(0xFF6C63FF), shape: BoxShape.circle),
                              child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        provider.currentUser.name,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      Text(
                        provider.currentUser.email,
                        style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 13),
                      ),
                      const SizedBox(height: 32),

                      // Section: Account Details
                      _buildSectionHeader(context, 'Account Info'),
                      const SizedBox(height: 12),
                      GlassCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            _buildReadOnlyField(context, label: 'Email', value: provider.currentUser.email, icon: Icons.email_outlined),
                            const SizedBox(height: 20),
                            _buildEditField(
                              context,
                              controller: _nameController,
                              label: 'Full Name',
                              icon: Icons.person_outline,
                              hint: 'Enter your name',
                            ),
                            const SizedBox(height: 20),
                            _buildEditField(
                              context,
                              controller: _bioController,
                              label: 'Bio',
                              icon: Icons.info_outline,
                              hint: 'Tell something about yourself...',
                              maxLines: 3,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Section: Identity
                      _buildSectionHeader(context, 'Personalization'),
                      const SizedBox(height: 12),
                      GlassCard(padding: const EdgeInsets.all(20), child: _buildColorPicker(context, provider)),
                      const SizedBox(height: 32),

                      // Section: App Icons
                      _buildSectionHeader(context, 'App Experience'),
                      const SizedBox(height: 12),
                      GlassCard(padding: const EdgeInsets.all(20), child: _buildImageGallery(context, provider)),
                      const SizedBox(height: 32),

                      const SizedBox(height: 32),
 
                      // Section: Media & Content
                      _buildSectionHeader(context, 'Media & Content'),
                      const SizedBox(height: 12),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          children: [
                            ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: const Color(0xFF48CAE4).withOpacity(0.1), shape: BoxShape.circle),
                                child: const Icon(Icons.perm_media_outlined, color: Color(0xFF48CAE4), size: 18),
                              ),
                              title: Text('Media, links, and docs', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white24),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => MediaGalleryScreen(
                                      roomId: 'global_${provider.currentUser.uid}',
                                      chatName: 'My Media',
                                      photoUrl: provider.currentUser.photoUrl,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
 
                      // Section: Actions
                      GlassCard(padding: EdgeInsets.zero, child: _buildLogoutButton(context)),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title.toUpperCase(),
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.2),
        ),
      ),
    );
  }

  Widget _buildImageGallery(BuildContext context, ProfileProvider provider) {
    final assetPaths = [
      'assets/images/icon_1.png',
      'assets/images/icon_2.png',
      'assets/images/icon_3.png',
      'assets/images/icon_4.png',
      'assets/images/icon_5.png',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Profile icons available soon',
              style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), fontSize: 13),
            ),
            if (provider.selectedAssetIcon != null)
              GestureDetector(
                onTap:
                    provider.isApplyingIcon
                        ? null
                        : () async {
                          try {
                            await provider.setAsAppIcon();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('App icon updated! ✓', style: GoogleFonts.poppins(color: Colors.white)),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } on PlatformException catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed: ${e.message}', style: GoogleFonts.poppins(color: Colors.white)),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          }
                        },
                child:
                    provider.isApplyingIcon
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(
                          'Set as App Icon',
                          style: GoogleFonts.poppins(color: const Color(0xFF6C63FF), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1,
          ),
          itemCount: assetPaths.length,
          itemBuilder: (context, index) {
            final assetPath = assetPaths[index];
            final isSelected = provider.selectedAssetIcon == assetPath;

            return GestureDetector(
              onTap: () => provider.setSelectedAssetIcon(assetPath),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF6C63FF) : Theme.of(context).dividerColor.withOpacity(0.1),
                    width: isSelected ? 2 : 1,
                  ),
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: [if (isSelected) BoxShadow(color: const Color(0xFF6C63FF).withOpacity(0.2), blurRadius: 8, spreadRadius: 1)],
                ),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(padding: const EdgeInsets.all(12), child: Image.asset(assetPath, fit: BoxFit.contain)),
                    ),
                    if (isSelected)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(color: Color(0xFF6C63FF), shape: BoxShape.circle),
                          child: const Icon(Icons.check, color: Colors.white, size: 10),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildColorPicker(BuildContext context, ProfileProvider provider) {
    final colorPresets = [0xFF6C63FF, 0xFFFF6B6B, 0xFF4ECDC4, 0xFFFFD93D, 0xFF6BCB77, 0xFF4D96FF, 0xFF9B59B6, 0xFFE67E22];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Message Theme Color',
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: colorPresets.length,
            itemBuilder: (context, index) {
              final colorHex = colorPresets[index];
              final isSelected = provider.selectedColor == colorHex;

              return GestureDetector(
                onTap: () => provider.setSelectedColor(colorHex),
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Color(colorHex),
                    shape: BoxShape.circle,
                    border: Border.all(color: isSelected ? Colors.white : Colors.transparent, width: 3),
                    boxShadow: [if (isSelected) BoxShadow(color: Color(colorHex).withOpacity(0.4), blurRadius: 8, spreadRadius: 2)],
                  ),
                  child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'This color will show up for your name & messages in group chats.',
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24), fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildReadOnlyField(BuildContext context, {required String label, required String value, required IconData icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: ThemeProvider.getGlassColor(context).withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ThemeProvider.getGlassBorderColor(context)),
          ),
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(value, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), fontSize: 14)),
              ),
              Icon(Icons.lock_outline, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24), size: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24), fontSize: 14),
            prefixIcon: Icon(icon, color: const Color(0xFF6C63FF), size: 20),
            filled: true,
            fillColor: ThemeProvider.getGlassColor(context).withOpacity(0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide(color: ThemeProvider.getGlassBorderColor(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return ListTile(
      onTap: () async {
        final authService = AuthService();
        final homeProvider = Provider.of<HomeProvider>(context, listen: false);

        await authService.signOut();
        homeProvider.clearUser();

        if (context.mounted) {
          Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
        }
      },
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), shape: BoxShape.circle),
        child: const Icon(Icons.logout, color: Colors.redAccent, size: 20),
      ),
      title: Text('Sign Out', style: GoogleFonts.poppins(color: Colors.redAccent, fontWeight: FontWeight.w600, fontSize: 16)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.redAccent),
    );
  }
}
