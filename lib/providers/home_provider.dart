import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class HomeProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _loadError = false;
  int _selectedIndex = 0;
  bool _isSearching = false;
  String _searchQuery = '';

  UserModel? get currentUser => _currentUser;
  bool get loadError => _loadError;
  int get selectedIndex => _selectedIndex;
  bool get isSearching => _isSearching;
  String get searchQuery => _searchQuery;

  void toggleSearch() {
    _isSearching = !_isSearching;
    if (!_isSearching) _searchQuery = '';
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> loadUser() async {
    _loadError = false;
    notifyListeners();
    try {
      UserModel? user = await _authService.getCurrentUserData();
      if (user == null) {
        await Future.delayed(const Duration(seconds: 2));
        user = await _authService.getCurrentUserData();
      }
      _currentUser = user;
      _loadError = user == null;
    } catch (_) {
      _loadError = true;
    }
    notifyListeners();
  }

  void setSelectedIndex(int index) {
    if (_selectedIndex == index) return;
    _selectedIndex = index;
    notifyListeners();
  }

  void clearUser() {
    _currentUser = null;
    _loadError = false;
    _selectedIndex = 0;
    notifyListeners();
  }
}


