import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  static const String _themeKey = 'theme_mode';

  ThemeProvider() {
    _loadTheme();
  }

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  // Professional Grayscale Palette
  static const Color kGray1 = Color(0xFFF8F9FA);
  static const Color kGray2 = Color(0xFFE9ECEF);
  static const Color kGray3 = Color(0xFFDEE2E6);
  static const Color kGray4 = Color(0xFFCED4DA);
  static const Color kGray5 = Color(0xFFADB5BD);
  static const Color kGray6 = Color(0xFF6C757D);
  static const Color kGray7 = Color(0xFF495057);
  static const Color kGray8 = Color(0xFF343A40);
  static const Color kGray9 = Color(0xFF212529);

  // Glassmorphism constants
  static const double glassBlur = 18.0; // Increased for a more "lush" glass effect
  static const double glassOpacity = 0.12;
  static const double glassBorderOpacity = 0.25;

  static Color getGlassColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? kGray1.withOpacity(0.08) : kGray9.withOpacity(0.03);
  }

  static Color getGlassBorderColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? kGray1.withOpacity(0.15) : kGray9.withOpacity(0.06);
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(_themeKey);
    if (themeIndex != null) {
      _themeMode = ThemeMode.values[themeIndex];
      notifyListeners();
    }
  }

  Future<void> toggleTheme() async {
    _themeMode = isDarkMode ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, _themeMode.index);
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: const Color(0xFF5E5CE6), // A more sophisticated purple/indigo
      scaffoldBackgroundColor: Colors.transparent, // Transparent to show background gradient
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFF1C1C1E)),
        titleTextStyle: GoogleFonts.poppins(color: const Color(0xFF1C1C1E), fontSize: 18, fontWeight: FontWeight.w600),
      ),
      colorScheme: const ColorScheme.light(
        primary: kGray8,
        secondary: kGray6,
        surface: kGray1,
        background: kGray2,
        onSurface: kGray9,
        onBackground: kGray9,
        surfaceVariant: kGray3,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF5E5CE6), width: 1.5),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: const Color(0xFF5E5CE6),
      scaffoldBackgroundColor: Colors.black, // Pure black background
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
      ),
      colorScheme: const ColorScheme.dark(
        primary: kGray2,
        secondary: kGray4,
        surface: Colors.black,
        background: Colors.black,
        onSurface: kGray1,
        onBackground: kGray1,
        surfaceVariant: kGray9,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1C1C1E),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF5E5CE6), width: 1.5),
        ),
      ),
    );
  }
}
