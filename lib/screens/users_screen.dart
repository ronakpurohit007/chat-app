// lib/screens/users_screen.dart

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';
import '../widgets/avatar_widget.dart';
import 'chat_screen.dart';
import 'create_group_screen.dart';
import '../providers/theme_provider.dart';
import '../widgets/glass_container.dart';

class UsersSearchProvider extends ChangeNotifier {
  final TextEditingController searchController = TextEditingController();
  String _searchQuery = '';

  String get searchQuery => _searchQuery;

  void updateSearch(String value) {
    _searchQuery = value.toLowerCase();
    notifyListeners();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

class UsersScreen extends StatelessWidget {
  final UserModel currentUser;

  const UsersScreen({super.key, required this.currentUser});

  // Falls back to email prefix if name is empty
  String _displayName(UserModel user) {
    if (user.name.trim().isNotEmpty) return user.name;
    return user.email.split('@').first;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UsersSearchProvider(),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: Theme.of(context).colorScheme.onSurface, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text('New Chat', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 20)),
        ),
        body: Container(
          color: Provider.of<ThemeProvider>(context).isDarkMode
              ? Colors.black
              : ThemeProvider.kGray1,
          child: Column(
            children: [
              // Search bar
              Consumer<UsersSearchProvider>(
                builder: (context, searchProvider, _) {
                  return Padding(
                    padding: EdgeInsets.only(left: 16, right: 16, top: MediaQuery.of(context).padding.top + kToolbarHeight + 8, bottom: 8),
                    child: TextField(
                      controller: searchProvider.searchController,
                      onChanged: searchProvider.updateSearch,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Search users...',
                        hintStyle: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), fontSize: 14),
                        prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38)),
                        filled: true,
                        fillColor: ThemeProvider.getGlassColor(context).withOpacity(0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                      ),
                    ),
                  );
                },
              ),

              // Users list
              Expanded(
                child: Consumer<UsersSearchProvider>(
                  builder: (context, searchProvider, _) {
                    final chatService = ChatService();
                    return StreamBuilder<List<UserModel>>(
                      stream: chatService.getAllUsers(currentUser.uid),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        var users = snapshot.data ?? [];

                        final query = searchProvider.searchQuery;
                        if (query.isNotEmpty) {
                          users = users.where((u) => u.name.toLowerCase().contains(query) || u.email.toLowerCase().contains(query)).toList();
                        }

                        if (users.isEmpty) {
                          return Center(
                            child: Text(
                              'No users found',
                              style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38)),
                            ),
                          );
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: users.length + 1,
                          separatorBuilder: (_, __) => Divider(color: Theme.of(context).dividerColor.withOpacity(0.05), indent: 80),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                  radius: 25,
                                  child: Icon(Icons.group_add_rounded, color: Theme.of(context).colorScheme.primary),
                                ),
                                title: Text('New group', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)),
                                onTap: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (context) => CreateGroupScreen(currentUser: currentUser)));
                                },
                              );
                            }
                            final user = users[index - 1];
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: GlassContainer(
                                borderRadius: 20,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                  leading: Stack(
                                    children: [
                                      AvatarWidget(name: _displayName(user), photoUrl: user.photoUrl, size: 50),
                                      if (user.isOnline)
                                        Positioned(
                                          bottom: 0,
                                          right: 0,
                                          child: Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                              color: Colors.greenAccent,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white.withOpacity(0.1), width: 2),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  title: Text(_displayName(user), style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
                                  subtitle: Text(
                                    user.isOnline ? 'Online' : user.email,
                                    style: GoogleFonts.poppins(
                                      color: user.isOnline ? Colors.greenAccent : Theme.of(context).colorScheme.onSurface.withOpacity(0.38),
                                      fontSize: 12,
                                    ),
                                  ),
                                  onTap: () async {
                                    final room = await chatService.getOrCreateChatRoom(currentUser, user);
                                    if (context.mounted) {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (_) => ChatScreen(
                                                chatRoomId: room.id,
                                                currentUser: currentUser,
                                                otherUserId: user.uid,
                                                otherUserName: user.name,
                                                otherUserPhoto: user.photoUrl,
                                              ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
