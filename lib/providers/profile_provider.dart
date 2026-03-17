import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class ProfileProvider extends ChangeNotifier {
  final _authService = AuthService();
  final UserModel currentUser;
  final SupabaseClient _supabase = Supabase.instance.client;

  File? _pickedImage;
  bool _isSaving = false;
  late int _selectedColor;
  String? _selectedAssetIcon;
  bool _isApplyingIcon = false;

  ProfileProvider({required this.currentUser}) {
    _selectedColor = currentUser.color;
    _loadSavedIcon();
  }

  File? get pickedImage => _pickedImage;
  bool get isSaving => _isSaving;
  int get selectedColor => _selectedColor;
  String? get selectedAssetIcon => _selectedAssetIcon;
  bool get isApplyingIcon => _isApplyingIcon;

  static const _iconChannel = MethodChannel('com.ronak.flutter_chat_app/icon');

  final Map<String, String> _iconNameMap = {
    'assets/images/icon_1.png': 'DefaultIcon',
    'assets/images/icon_2.png': 'Icon2',
    'assets/images/icon_3.png': 'Icon3',
    'assets/images/icon_4.png': 'Icon4',
    'assets/images/icon_5.png': 'Icon5',
  };

  void setPickedImage(File? image) {
    _pickedImage = image;
    notifyListeners();
  }

  void setSelectedColor(int color) {
    _selectedColor = color;
    notifyListeners();
  }

  void setSelectedAssetIcon(String? icon) {
    _selectedAssetIcon = icon;
    notifyListeners();
  }

  Future<void> _loadSavedIcon() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIconName = prefs.getString('selected_app_icon');
    if (savedIconName == null) return;

    final entry = _iconNameMap.entries.firstWhere((e) => e.value == savedIconName, orElse: () => const MapEntry('', ''));
    if (entry.key.isNotEmpty) {
      _selectedAssetIcon = entry.key;
      notifyListeners();
    }
  }

  Future<String?> _uploadImage(File file) async {
    final path = 'profile_images/${currentUser.uid}.jpg';
    await _supabase.storage.from('avatars').upload(
      path, 
      file,
      fileOptions: const FileOptions(upsert: true),
    );
    return _supabase.storage.from('avatars').getPublicUrl(path);
  }

  Future<bool> saveProfile({required String name, required String bio}) async {
    if (name.isEmpty) return false;

    _isSaving = true;
    notifyListeners();

    try {
      String? newPhotoUrl;
      if (_pickedImage != null) {
        newPhotoUrl = await _uploadImage(_pickedImage!);
      }

      await _authService.updateProfile(
        uid: currentUser.uid,
        name: name,
        bio: bio,
        photoUrl: newPhotoUrl,
        color: _selectedColor,
      );
      return true;
    } catch (e) {
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> setAsAppIcon() async {
    if (_selectedAssetIcon == null) return;
    final iconName = _iconNameMap[_selectedAssetIcon];
    if (iconName == null) return;

    _isApplyingIcon = true;
    notifyListeners();

    try {
      await _iconChannel.invokeMethod('setIcon', {'iconName': iconName});
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_app_icon', iconName);
    } catch (e) {
      rethrow;
    } finally {
      _isApplyingIcon = false;
      notifyListeners();
    }
  }
}
