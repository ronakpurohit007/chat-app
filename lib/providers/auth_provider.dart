import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../screens/home_screen.dart';
import '../screens/setup_profile_screen.dart';
import 'home_provider.dart';
import 'package:provider/provider.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool _isLoginLoading = false;
  bool _isSignupLoading = false;
  bool _loginObscurePassword = true;
  bool _signupObscurePassword = true;
  bool _signupObscureConfirm = true;

  bool get isLoginLoading => _isLoginLoading;
  bool get isSignupLoading => _isSignupLoading;
  bool get loginObscurePassword => _loginObscurePassword;
  bool get signupObscurePassword => _signupObscurePassword;
  bool get signupObscureConfirm => _signupObscureConfirm;

  void toggleLoginPasswordVisibility() {
    _loginObscurePassword = !_loginObscurePassword;
    notifyListeners();
  }

  void toggleSignupPasswordVisibility() {
    _signupObscurePassword = !_signupObscurePassword;
    notifyListeners();
  }

  void toggleSignupConfirmVisibility() {
    _signupObscureConfirm = !_signupObscureConfirm;
    notifyListeners();
  }

  Future<void> login({
    required BuildContext context,
    required String email,
    required String password,
  }) async {
    if (_isLoginLoading) return;
    _isLoginLoading = true;
    notifyListeners();

    try {
      await _authService.signIn(email: email, password: password);
      
      if (context.mounted) {
        // Refresh HomeProvider with new user data
        await Provider.of<HomeProvider>(context, listen: false).loadUser();
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      _isLoginLoading = false;
      notifyListeners();
    }
  }

  Future<void> signup({
    required BuildContext context,
    required String email,
    required String password,
  }) async {
    if (_isSignupLoading) return;
    _isSignupLoading = true;
    notifyListeners();

    try {
      final user = await _authService.signUp(
        email: email,
        password: password,
      );
      if (context.mounted && user != null) {
        // Refresh HomeProvider with new user data
        await Provider.of<HomeProvider>(context, listen: false).loadUser();

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => SetupProfileScreen(currentUser: user)),
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      _isSignupLoading = false;
      notifyListeners();
    }
  }
}

