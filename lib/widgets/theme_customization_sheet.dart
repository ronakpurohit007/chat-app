import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/chat_room_model.dart';
import '../services/chat_service.dart';

class ThemeCustomizationSheet extends StatefulWidget {
  final String chatRoomId;
  final ChatRoomModel initialRoom;

  const ThemeCustomizationSheet({
    super.key,
    required this.chatRoomId,
    required this.initialRoom,
  });

  static Future<void> show(BuildContext context, {required String chatRoomId, required ChatRoomModel room}) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ThemeCustomizationSheet(chatRoomId: chatRoomId, initialRoom: room),
    );
  }

  @override
  State<ThemeCustomizationSheet> createState() => _ThemeCustomizationSheetState();
}

class _ThemeCustomizationSheetState extends State<ThemeCustomizationSheet> {
  final _chatService = ChatService();
  late ChatRoomModel _currentRoom;

  @override
  void initState() {
    super.initState();
    _currentRoom = widget.initialRoom;
  }

  Future<void> _updateTheme({int? bgHex, int? bgHex2, int? bubbleHex}) async {
    // Optimistically update local state if needed, though StreamBuilder in screens usually handles this.
    // However, since this is a bottom sheet, we might want to see changes immediately.
    await _chatService.updateChatTheme(
      roomId: widget.chatRoomId,
      backgroundHex: bgHex,
      backgroundHex2: bgHex2,
      bubbleHex: bubbleHex,
    );
    
    // Refresh local state to show selection in real-time
    setState(() {
      if (bgHex != null || bgHex2 != null || (bgHex == null && bgHex2 == null)) {
         _currentRoom = _currentRoom.copyWith(
           backgroundHex: bgHex,
           backgroundHex2: bgHex2,
         );
      }
      if (bubbleHex != null) {
        _currentRoom = _currentRoom.copyWith(bubbleHex: bubbleHex);
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chat theme updated!'), duration: Duration(seconds: 1)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<int> bgPresets = [
      0xFF0F0F1A, // Default Dark
      0xFF1A1A2E, // Deep Blue
      0xFF2D1B36, // Plum
      0xFF1B262C, // Navy
      0xFF222831, // Gunmetal
      0xFF000000, // True Black
    ];

    final List<Map<String, dynamic>> bgGradients = [
      {'val1': 0xFF0F2027, 'val2': 0xFF203A43},
      {'val1': 0xFF121212, 'val2': 0xFF2C3E50},
      {'val1': 0xFF1D2671, 'val2': 0xFFC33764},
      {'val1': 0xFF0F0C29, 'val2': 0xFF302B63},
      {'val1': 0xFF232526, 'val2': 0xFF414345},
      {'val1': 0xFF654ea3, 'val2': 0xFFeaafc8},
      {'val1': 0xFF11998e, 'val2': 0xFF38ef7d},
      {'val1': 0xFFFC466B, 'val2': 0xFF3F5EFB},
    ];

    final List<int> bubblePresets = [
      0xFF6C63FF, 0xFFFF6B6B, 0xFF4ECDC4, 0xFFFFD93D, 0xFF6BCB77, 0xFF4D96FF, 0xFF9B59B6, 0xFFE67E22,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, spreadRadius: 5)],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Theme.of(context).dividerColor.withOpacity(0.2), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Theme & Wallpaper',
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 24),

            _buildSectionHeader('SOLID BACKGROUND'),
            _buildPresetsList(bgPresets, (val) => _updateTheme(bgHex: val, bgHex2: null), (val) => _currentRoom.backgroundHex2 == null && (_currentRoom.backgroundHex ?? 0xFF0F0F1A) == val),

            const SizedBox(height: 24),
            _buildSectionHeader('GRADIENT BACKGROUND'),
            _buildGradientList(bgGradients),

            const SizedBox(height: 24),
            _buildSectionHeader('MESSAGE BUBBLE COLOR'),
            _buildPresetsList(bubblePresets, (val) => _updateTheme(bubbleHex: val), (val) => (_currentRoom.bubbleHex ?? 0xFF6C63FF) == val, isCircle: true),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Text(
        title,
        style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.primary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildPresetsList(List<int> presets, Function(int) onTap, bool Function(int) isSelected, {bool isCircle = false}) {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: presets.length,
        itemBuilder: (context, index) {
          final colorHex = presets[index];
          final selected = isSelected(colorHex);
          return GestureDetector(
            onTap: () => onTap(colorHex),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Color(colorHex),
                shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: isCircle ? null : BorderRadius.circular(12),
                border: Border.all(color: selected ? const Color(0xFF6C63FF) : Colors.transparent, width: 3),
                boxShadow: [if (selected) BoxShadow(color: const Color(0xFF6C63FF).withOpacity(0.3), blurRadius: 8, spreadRadius: 2)],
              ),
              child: selected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
            ),
          );
        },
      ),
    );
  }

  Widget _buildGradientList(List<Map<String, dynamic>> gradients) {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: gradients.length,
        itemBuilder: (context, index) {
          final c1 = gradients[index]['val1'] as int;
          final c2 = gradients[index]['val2'] as int;
          final selected = _currentRoom.backgroundHex == c1 && _currentRoom.backgroundHex2 == c2;
          return GestureDetector(
            onTap: () => _updateTheme(bgHex: c1, bgHex2: c2),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(c1), Color(c2)]),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: selected ? const Color(0xFF6C63FF) : Colors.transparent, width: 3),
                boxShadow: [if (selected) BoxShadow(color: const Color(0xFF6C63FF).withOpacity(0.3), blurRadius: 8, spreadRadius: 2)],
              ),
              child: selected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
            ),
          );
        },
      ),
    );
  }
}
