// lib/screens/home_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../models/chat_room_model.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';
import '../widgets/avatar_widget.dart';
import 'chat_screen.dart';
import 'users_screen.dart';
import 'profile_screen.dart';
import 'status_screen.dart';
import 'call_list_screen.dart';
import '../widgets/incoming_call_dialog.dart';
import '../widgets/bouncing_widget.dart';
import 'package:provider/provider.dart';
import '../providers/home_provider.dart';
import '../widgets/glass_container.dart';
import '../providers/theme_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final homeProvider = Provider.of<HomeProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currentUser = homeProvider.currentUser;

    if (currentUser == null) {
      if (homeProvider.loadError) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
                const SizedBox(height: 12),
                Text('Failed to load user data', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF)),
                  onPressed: () => homeProvider.loadUser(),
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: Text('Retry', style: GoogleFonts.poppins(color: Colors.white)),
                ),
              ],
            ),
          ),
        );
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return IncomingCallListener(currentUserId: currentUser.uid, child: _HomeScaffold(currentUser: currentUser, themeProvider: themeProvider));
  }
}

class _HomeScaffold extends StatelessWidget {
  final ThemeProvider themeProvider;
  final UserModel currentUser;

  const _HomeScaffold({required this.themeProvider, required this.currentUser});

  Future<void> _openProfile(BuildContext context) async {
    final updated = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ProfileScreen(currentUser: currentUser)));
    if (updated == true) {
      final homeProvider = Provider.of<HomeProvider>(context, listen: false);
      await homeProvider.loadUser();
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeProvider = Provider.of<HomeProvider>(context);
    final selectedIndex = homeProvider.selectedIndex;

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        centerTitle: false,
        title:
            homeProvider.isSearching
                ? TextField(
                  autofocus: true,
                  style: GoogleFonts.poppins(fontSize: 18),
                  decoration: InputDecoration(
                    hintText: 'Search chats...',
                    hintStyle: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 18),
                    border: InputBorder.none,
                    filled: false,
                  ),
                  onChanged: homeProvider.setSearchQuery,
                )
                : Text(
                  selectedIndex == 0
                      ? 'Chats'
                      : selectedIndex == 1
                      ? 'Updates'
                      : 'Calls',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 20, letterSpacing: -0.5),
                ),
        elevation: 0,

        backgroundColor: Colors.transparent,
        leading: homeProvider.isSearching ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: homeProvider.toggleSearch) : null,
        actions: [
          if (!homeProvider.isSearching) IconButton(icon: const Icon(Icons.search), onPressed: homeProvider.toggleSearch),
          if (homeProvider.isSearching && homeProvider.searchQuery.isNotEmpty)
            IconButton(icon: const Icon(Icons.close), onPressed: () => homeProvider.setSearchQuery('')),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) {
              return IconButton(
                icon: Icon(
                  themeProvider.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                onPressed: () => themeProvider.toggleTheme(),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0, left: 4.0),
            child: BouncingWidget(
              onTap: () => _openProfile(context),
              child: Hero(tag: 'profile_avatar', child: AvatarWidget(name: currentUser.name, photoUrl: currentUser.photoUrl, size: 36)),
            ),
          ),
        ],
      ),
      body: Container(
        color: themeProvider.isDarkMode ? Colors.black : ThemeProvider.kGray1,
        child: IndexedStack(
          index: selectedIndex,
          children: [_ChatsTab(currentUser: currentUser), const StatusScreen(), CallListScreen(currentUser: currentUser)],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: homeProvider.setSelectedIndex,
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.camera_alt_outlined), activeIcon: Icon(Icons.camera_alt), label: 'Status'),
          BottomNavigationBarItem(icon: Icon(Icons.call_outlined), activeIcon: Icon(Icons.call), label: 'Calls'),
        ],
      ),
      floatingActionButton:
          selectedIndex == 0
              ? FloatingActionButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => UsersScreen(currentUser: currentUser)));
                },
                child: const Icon(Icons.chat, color: Colors.white),
              )
              : null,
    );
  }
}

class _ChatsTab extends StatelessWidget {
  final UserModel currentUser;

  const _ChatsTab({required this.currentUser});

  @override
  Widget build(BuildContext context) {
    final chatService = ChatService();

    return StreamBuilder<List<ChatRoomModel>>(
      stream: chatService.getChatRooms(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF96E7F9)));
        }

        final homeProvider = Provider.of<HomeProvider>(context);
        final searchQuery = homeProvider.searchQuery.toLowerCase();

        var rooms = snapshot.data ?? [];

        if (searchQuery.isNotEmpty) {
          rooms =
              rooms.where((room) {
                if (room.isGroup) {
                  return (room.groupName ?? '').toLowerCase().contains(searchQuery);
                } else {
                  final otherName = room.getOtherMemberName(currentUser.uid).toLowerCase();
                  return otherName.contains(searchQuery);
                }
              }).toList();
        }

        final favRooms = rooms.where((r) => r.favorites.contains(currentUser.uid)).toList();

        final topPadding = MediaQuery.of(context).padding.top + kToolbarHeight;

        if (rooms.isEmpty) {
          return Padding(
            padding: EdgeInsets.only(top: topPadding),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    searchQuery.isEmpty ? Icons.chat_bubble_outline : Icons.search_off,
                    size: 72,
                    color: Theme.of(context).colorScheme.onBackground.withOpacity(0.1),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    searchQuery.isEmpty ? 'No conversations yet' : 'No results found',
                    style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.3), fontSize: 16),
                  ),
                  if (searchQuery.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Start chatting with someone!',
                      style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.2), fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            SizedBox(height: topPadding),
            if (favRooms.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      'FAVORITES',
                      style: GoogleFonts.poppins(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 110,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: favRooms.length,
                  itemBuilder: (context, fIndex) {
                    final room = favRooms[fIndex];
                    final otherId = room.getOtherMemberId(currentUser.uid);

                    return StreamBuilder<UserModel?>(
                      stream: room.isGroup ? Stream.value(null) : chatService.getUser(otherId),
                      builder: (context, uSnap) {
                        final name = room.isGroup ? (room.groupName ?? 'Group') : (uSnap.data?.name ?? room.getOtherMemberName(currentUser.uid));
                        final photo =
                            room.isGroup ? (room.groupPhoto ?? '') : (uSnap.data?.photoUrl ?? room.getOtherMemberPhoto(currentUser.uid));

                        return BouncingWidget(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => ChatScreen(
                                          chatRoomId: room.id,
                                          currentUser: currentUser,
                                          otherUserId: room.isGroup ? '' : otherId,
                                          otherUserName: name,
                                          otherUserPhoto: photo,
                                          isGroup: room.isGroup,
                                        ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: GlassContainer(
                              width: 85,
                              borderRadius: 16,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AvatarWidget(name: name, photoUrl: photo, size: 52),
                                  const SizedBox(height: 8),
                                  Text(
                                    name,
                                    style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Divider(color: Theme.of(context).dividerColor.withOpacity(0.05), indent: 20, endIndent: 20),
            ],
            if (rooms.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      'CHATS',
                      style: GoogleFonts.poppins(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: rooms.length,
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  final otherId = room.getOtherMemberId(currentUser.uid);
                  final unread = room.unreadCount[currentUser.uid] ?? 0;

                  if (unread > 0) {
                    chatService.markDelivered(room.id, currentUser.uid);
                  }

                  Widget buildTile() {
                    if (room.isGroup) {
                      final groupName = room.groupName ?? 'Group';
                      final groupPhoto = room.groupPhoto ?? '';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        leading: AvatarWidget(name: groupName, photoUrl: groupPhoto, size: 52),
                        title: Row(
                          children: [
                            Icon(Icons.group, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), size: 16),
                            const SizedBox(width: 6),
                            Expanded(child: Text(groupName, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15), maxLines: 1)),
                          ],
                        ),
                        subtitle: Text(
                          room.lastMessage.isEmpty ? 'Tap to start chatting' : room.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: unread > 0 ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                            fontSize: 13,
                            fontWeight: unread > 0 ? FontWeight.w500 : FontWeight.normal,
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              timeago.format(room.lastMessageTime, allowFromNow: true),
                              style: GoogleFonts.poppins(
                                color: unread > 0 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                                fontSize: 11,
                              ),
                            ),
                            if (unread > 0) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
                                child: Text('$unread', style: GoogleFonts.poppins(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (_) => ChatScreen(
                                    chatRoomId: room.id,
                                    currentUser: currentUser,
                                    otherUserId: '',
                                    otherUserName: groupName,
                                    otherUserPhoto: groupPhoto,
                                    isGroup: true,
                                  ),
                            ),
                          );
                        },
                      );
                    }

                    return StreamBuilder<UserModel?>(
                      stream: chatService.getUser(otherId),
                      builder: (context, userSnap) {
                        final liveUser = userSnap.data;
                        final otherName = liveUser?.name ?? room.getOtherMemberName(currentUser.uid);
                        final otherPhoto = liveUser?.photoUrl ?? room.getOtherMemberPhoto(currentUser.uid);

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          leading: AvatarWidget(name: otherName, photoUrl: otherPhoto, size: 52),
                          title: Text(otherName, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
                          subtitle: Text(
                            room.lastMessage.isEmpty ? 'Tap to start chatting' : room.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: unread > 0 ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                              fontSize: 13,
                              fontWeight: unread > 0 ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                timeago.format(room.lastMessageTime, allowFromNow: true),
                                style: GoogleFonts.poppins(
                                  color: unread > 0 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                                  fontSize: 11,
                                ),
                              ),
                              if (unread > 0) ...[
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
                                  child: Text('$unread', style: GoogleFonts.poppins(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                                ),
                              ],
                            ],
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => ChatScreen(
                                      chatRoomId: room.id,
                                      currentUser: currentUser,
                                      otherUserId: otherId,
                                      otherUserName: otherName,
                                      otherUserPhoto: otherPhoto,
                                    ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: GlassContainer(borderRadius: 24, child: buildTile()),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
