import 'dart:ui';
import 'package:flutter/material.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../widgets/avatar_widget.dart';
import 'chat_screen.dart';

class CreateGroupProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  final AuthService _authService = AuthService();
  final TextEditingController groupNameController = TextEditingController();

  List<UserModel> _allUsers = [];
  final Set<UserModel> _selectedUsers = {};
  bool _isLoading = true;
  bool _isCreating = false;

  List<UserModel> get allUsers => _allUsers;
  Set<UserModel> get selectedUsers => _selectedUsers;
  bool get isLoading => _isLoading;
  bool get isCreating => _isCreating;

  Future<void> loadUsers(String currentUserId) async {
    _isLoading = true;
    notifyListeners();
    final users = await _authService.getAllUsers();
    _allUsers = users.where((u) => u.uid != currentUserId).toList();
    _isLoading = false;
    notifyListeners();
  }

  void toggleUserSelection(UserModel user) {
    if (_selectedUsers.contains(user)) {
      _selectedUsers.remove(user);
    } else {
      _selectedUsers.add(user);
    }
    notifyListeners();
  }

  Future<void> createGroup({
    required BuildContext context,
    required UserModel currentUser,
  }) async {
    final groupName = groupNameController.text.trim();
    if (groupName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a group name')),
      );
      return;
    }
    if (_selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one participant')),
      );
      return;
    }

    _isCreating = true;
    notifyListeners();

    try {
      final room = await _chatService.createGroupChat(
        groupName: groupName,
        selectedUsers: _selectedUsers.toList(),
        currentUser: currentUser,
      );

      if (context.mounted) {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              chatRoomId: room.id,
              currentUser: currentUser,
              otherUserId: '',
              otherUserName: room.groupName ?? 'Group',
              otherUserPhoto: room.groupPhoto ?? '',
              isGroup: true,
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create group: $e')),
        );
      }
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    groupNameController.dispose();
    super.dispose();
  }
}

class CreateGroupScreen extends StatelessWidget {
  final UserModel currentUser;

  const CreateGroupScreen({Key? key, required this.currentUser}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CreateGroupProvider()..loadUsers(currentUser.uid),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text('New Group', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          actions: [
            Consumer<CreateGroupProvider>(
              builder: (context, provider, _) {
                if (provider.selectedUsers.isEmpty) return const SizedBox.shrink();
                return TextButton(
                  onPressed: provider.isCreating
                      ? null
                      : () => provider.createGroup(context: context, currentUser: currentUser),
                  child: provider.isCreating
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(
                          'Create',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF6C63FF),
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                );
              },
            ),
          ],
        ),
        body: Consumer<CreateGroupProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            return Column(
              children: [
                // Group Name Input
                Padding(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: MediaQuery.of(context).padding.top + kToolbarHeight + 16,
                    bottom: 16,
                  ),
                  child: TextField(
                    controller: provider.groupNameController,
                    style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Group Name',
                      hintStyle: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38)),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: Icon(Icons.group, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54)),
                    ),
                  ),
                ),

                // Selected Users Strip
                if (provider.selectedUsers.isNotEmpty)
                  Container(
                    height: 90,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.05)))),
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: provider.selectedUsers.length,
                      itemBuilder: (context, index) {
                        final user = provider.selectedUsers.elementAt(index);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                children: [
                                  AvatarWidget(name: user.name, photoUrl: user.photoUrl, size: 48),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: GestureDetector(
                                      onTap: () => provider.toggleUserSelection(user),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                                        child: const Icon(Icons.close, size: 12, color: Colors.white),
                                      ),
                                    ),
                                  )
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(user.name.split(' ').first, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 11)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                // Contact List Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Participants', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ),

                // Full Contact List
                Expanded(
                  child: ListView.builder(
                    itemCount: provider.allUsers.length,
                    itemBuilder: (context, index) {
                      final user = provider.allUsers[index];
                      final isSelected = provider.selectedUsers.contains(user);

                      return ListTile(
                        leading: AvatarWidget(name: user.name, photoUrl: user.photoUrl, size: 48),
                        title: Text(user.name, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                        subtitle: Text(user.email, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), fontSize: 12)),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: Color(0xFF6C63FF))
                            : Icon(Icons.circle_outlined, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24)),
                        onTap: () => provider.toggleUserSelection(user),
                      );
                    },
                  ),
                )
              ],
            );
          },
        ),
      ),
    );
  }
}

