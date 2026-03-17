// lib/screens/group_details_screen.dart

import 'dart:ui';
import 'package:flutter/material.dart';

import 'package:google_fonts/google_fonts.dart';
import '../models/chat_room_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../widgets/avatar_widget.dart';
import '../widgets/glass_card.dart';
import 'media_gallery_screen.dart';
import '../widgets/media_viewer_screens.dart';

class GroupDetailsScreen extends StatefulWidget {
  final String chatRoomId;
  final bool isGroup;
  final String? otherUserName;
  final String? otherUserPhoto;
  final UserModel currentUser;

  const GroupDetailsScreen({
    super.key,
    required this.chatRoomId,
    this.isGroup = true,
    this.otherUserName,
    this.otherUserPhoto,
    required this.currentUser,
  });

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  final _chatService = ChatService();
  final _authService = AuthService();

  Future<void> _showAddMemberSheet(ChatRoomModel room) async {
    // Load all users and filter out those already in the group
    final allUsers = await _authService.getAllUsers();
    if (!mounted) return;
    final notInGroup = allUsers.where((u) => !room.members.contains(u.uid) && u.uid != widget.currentUser.uid).toList();

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        if (notInGroup.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Center(
              child: Text(
                'All contacts are already in this group.',
                style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54)),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder:
              (_, controller) => Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Theme.of(context).dividerColor.withOpacity(0.1), borderRadius: BorderRadius.circular(2)),
                    ),
                    const SizedBox(height: 12),
                    Text('Add Member', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        controller: controller,
                        itemCount: notInGroup.length,
                        itemBuilder: (_, i) {
                          final user = notInGroup[i];
                          return ListTile(
                            leading: AvatarWidget(name: user.name, photoUrl: user.photoUrl, size: 46),
                            title: Text(user.name, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                            subtitle: Text(
                              user.email,
                              style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), fontSize: 12),
                            ),
                            trailing: const Icon(Icons.add_circle, color: Color(0xFF6C63FF)),
                            onTap: () async {
                              Navigator.pop(ctx);
                              await _chatService.addMember(widget.chatRoomId, user);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${user.name} added to group.')));
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
        );
      },
    );
  }

  Future<void> _confirmClearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Clear Chat', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            content: Text(
              'Are you sure you want to delete ALL messages for everyone?',
              style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Clear', style: GoogleFonts.poppins(color: Colors.redAccent, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
    );
    if (confirmed == true && mounted) {
      await _chatService.clearChat(widget.chatRoomId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All messages cleared.')));
      }
    }
  }

  Future<void> _confirmRemoveMember(String memberId, String memberName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Remove Member', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            content: Text(
              'Remove $memberName from this group?',
              style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Remove', style: GoogleFonts.poppins(color: Colors.orangeAccent, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
    );
    if (confirmed == true && mounted) {
      await _chatService.removeMember(widget.chatRoomId, memberId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$memberName removed from the group.')));
      }
    }
  }




  Widget _buildHeaderAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFF6C63FF).withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(icon, color: const Color(0xFF6C63FF), size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.isGroup ? 'Group Info' : 'Contact Info',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Theme.of(context).colorScheme.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<ChatRoomModel?>(
        stream: _chatService.getChatRoom(widget.chatRoomId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)));
          }

          final room = snapshot.data;
          if (room == null) {
            return Center(
              child: Text('Chat not found.', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38))),
            );
          }

          final isAdmin = widget.isGroup && room.adminId == widget.currentUser.uid;
          final currentUid = widget.currentUser.uid;

          return Stack(
            children: [
              ListView(
                padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + kToolbarHeight + 16, bottom: 40),
                children: [
                  // --- Group/User Header ---
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                    child: Column(
                      children: [
                        // Group/User Avatar
                        Hero(
                          tag: room.id,
                          child: Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF6C63FF).withOpacity(0.4), width: 4),
                              boxShadow: [BoxShadow(color: const Color(0xFF6C63FF).withOpacity(0.1), blurRadius: 25, spreadRadius: 5)],
                            ),
                            child: GestureDetector(
                              onTap: () {
                                final name = widget.isGroup ? (room.groupName ?? 'Group') : (widget.otherUserName ?? 'User');
                                final photo = widget.isGroup ? (room.groupPhoto ?? '') : (widget.otherUserPhoto ?? '');
                                if (photo.isNotEmpty) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => FullScreenImageViewer(imageUrl: photo, title: name),
                                    ),
                                  );
                                }
                              },
                              child: ClipOval(
                                child:
                                    widget.isGroup
                                        ? AvatarWidget(name: room.groupName ?? 'Group', photoUrl: room.groupPhoto ?? '', size: 130)
                                        : AvatarWidget(name: widget.otherUserName ?? 'User', photoUrl: widget.otherUserPhoto ?? '', size: 130),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
    
                        // Group/User Name
                        Text(
                          widget.isGroup ? (room.groupName ?? 'Group Name') : (widget.otherUserName ?? 'User'),
                          style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5),
                          textAlign: TextAlign.center,
                        ),
    
                        // Detail Subtitle
                        Text(
                          widget.isGroup ? '${room.members.length} members' : 'Direct Message',
                          style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 14),
                        ),
    
                        const SizedBox(height: 32),
    
                        // --- Action Buttons ---
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildHeaderAction(Icons.chat_bubble_outline, 'Chat', () => Navigator.pop(context)),
                            if (widget.isGroup) _buildHeaderAction(Icons.person_add_outlined, 'Add', () => _showAddMemberSheet(room)),
                            _buildHeaderAction(Icons.cleaning_services_outlined, 'Clear', _confirmClearChat),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
    
                  // --- Participants (Group only) ---
                  if (widget.isGroup) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'PARTICIPANTS',
                            style: GoogleFonts.poppins(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                          if (isAdmin)
                            TextButton(
                              onPressed: () => _showAddMemberSheet(room),
                              child: Text(
                                'Add Member',
                                style: GoogleFonts.poppins(color: const Color(0xFF6C63FF), fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
    
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          children: [
                            ...room.members.map((uid) {
                              final name = room.memberNames[uid] ?? 'User';
                              final photo = room.memberPhotos[uid] ?? '';
                              final isMemberAdmin = room.adminId == uid;
                              final isMe = uid == currentUid;
    
                              return ListTile(
                                leading: AvatarWidget(name: name, photoUrl: photo, size: 40),
                                title: Text(isMe ? 'You' : name, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500)),
                                onTap: isMe ? null : () {
                                  // Navigate to the member's profile
                                  // We need a roomId for this? Or we can just show their info.
                                  // For now, staying on this screen or navigating to a "Contact Info" version 
                                  // requires a chatRoomId which we might not have yet.
                                  // But we can get or create it.
                                },
                                onLongPress: (isAdmin && !isMe && !isMemberAdmin) ? () => _confirmRemoveMember(uid, name) : null,
                                trailing:
                                    (isAdmin && !isMe && !isMemberAdmin)
                                        ? IconButton(
                                          icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                                          tooltip: 'Remove Member',
                                          onPressed: () => _confirmRemoveMember(uid, name),
                                        )
                                        : null,
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
    
                  Divider(color: Theme.of(context).dividerColor.withOpacity(0.1), height: 40),
    
                  // --- Options Section ---
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      'OPTIONS',
                      style: GoogleFonts.poppins(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
    
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          // Media
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: const Color(0xFF48CAE4).withOpacity(0.15), shape: BoxShape.circle),
                              child: const Icon(Icons.perm_media_outlined, color: Color(0xFF48CAE4), size: 22),
                            ),
                            title: Text('Media, links, and docs', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MediaGalleryScreen(
                                    roomId: widget.chatRoomId,
                                    chatName: widget.isGroup ? (room.groupName ?? 'Group') : (widget.otherUserName ?? 'Chat'),
                                    photoUrl: widget.isGroup ? room.groupPhoto : widget.otherUserPhoto,
                                  ),
                                ),
                              );
                            },
                          ),
                          const Divider(indent: 70),
                          // Favorites
                          (() {
                            final isFavorite = room.favorites.contains(currentUid);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: Colors.amber.withOpacity(0.15), shape: BoxShape.circle),
                                child: Icon(isFavorite ? Icons.star : Icons.star_border, color: Colors.amber, size: 22),
                              ),
                              title: Text(isFavorite ? 'Remove from Favorites' : 'Add to Favorites', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                              onTap: () async {
                                await _chatService.toggleFavorite(widget.chatRoomId, currentUid, !isFavorite);
                              },
                            );
                          })(),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 50),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
