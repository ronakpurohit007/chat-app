// lib/services/auth_service.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;
  User? get currentUser => _supabase.auth.currentUser;

  // Sign Up
  Future<UserModel?> signUp({required String email, required String password}) async {
    try {
      final response = await _supabase.auth.signUp(email: email, password: password);
      if (response.user == null) return null;

      final user = UserModel(uid: response.user!.id, name: '', email: email, isOnline: true, lastSeen: DateTime.now());

      // Use upsert instead of insert
      await _supabase.from('users').upsert(user.toMap());
      return user;
    } catch (e) {
      print('AuthService.signUp error: $e');
      throw _handleError(e);
    }
  }

  // Sign In
  Future<UserModel?> signIn({required String email, required String password}) async {
    try {
      final response = await _supabase.auth.signInWithPassword(email: email, password: password);
      if (response.user == null) return null;

      await _supabase.from('users').update({'is_online': true, 'last_seen': DateTime.now().toIso8601String()}).eq('id', response.user!.id);

      final data = await _supabase.from('users').select().eq('id', response.user!.id).single();
      return UserModel.fromMap(data);
    } catch (e) {
      print('AuthService.signIn error: $e');
      throw _handleError(e);
    }
  }

  // Get current user data
  Future<UserModel?> getCurrentUserData() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      final data = await _supabase.from('users').select().eq('id', user.id).maybeSingle();

      if (data == null) {
        final newUser = UserModel(
          uid: user.id,
          name: user.userMetadata?['full_name'] ?? 'User',
          email: user.email ?? '',
          photoUrl: user.userMetadata?['avatar_url'] ?? '',
          isOnline: true,
          lastSeen: DateTime.now(),
        );
        // Use upsert instead of insert to avoid duplicate key error
        await _supabase.from('users').upsert(newUser.toMap());
        return newUser;
      }

      return UserModel.fromMap(data);
    } catch (e) {
      print('getCurrentUserData error: $e');
      return null;
    }
  }

  // Sign Out
  Future<void> signOut() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      await _supabase.from('users').update({'is_online': false, 'last_seen': DateTime.now().toIso8601String()}).eq('id', user.id);
    }
    await _supabase.auth.signOut();
  }

  // Get All Users (for group creation and user list)
  Future<List<UserModel>> getAllUsers() async {
    try {
      final data = await _supabase.from('users').select();
      return (data as List).map((u) => UserModel.fromMap(u)).toList();
    } catch (e) {
      print('AuthService.getAllUsers error: $e');
      return [];
    }
  }

  // Update current user's profile
  Future<void> updateProfile({required String uid, String? name, String? bio, String? photoUrl, int? color}) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (bio != null) data['bio'] = bio;
      if (photoUrl != null) data['photo_url'] = photoUrl;
      if (color != null) data['color'] = color;

      if (data.isEmpty) return;

      await _supabase.from('users').update(data).eq('id', uid);
    } catch (e) {
      print('AuthService.updateProfile error: $e');
      throw _handleError(e);
    }
  }

  String _handleError(dynamic e) {
    if (e is AuthException) {
      return e.message;
    }
    return e.toString();
  }
}
