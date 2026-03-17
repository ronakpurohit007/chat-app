// lib/screens/chat_screen.dart

import 'dart:io';
import 'dart:ui';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' as emoji;
import 'package:timeago/timeago.dart' as timeago;
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';
import '../widgets/avatar_widget.dart';
import '../widgets/theme_customization_sheet.dart';
import '../widgets/message_bubble.dart';
import 'call_screen.dart';
import 'group_details_screen.dart';
import 'media_gallery_screen.dart';
import '../providers/chat_provider.dart';

class ChatScreen extends StatelessWidget {
  final String chatRoomId;
  final UserModel currentUser;
  final String otherUserId;
  final String otherUserName;
  final String otherUserPhoto;
  final bool isGroup;

  const ChatScreen({
    super.key,
    required this.chatRoomId,
    required this.currentUser,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserPhoto,
    this.isGroup = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChatProvider(chatRoomId: chatRoomId, currentUserId: currentUser.uid, currentUserName: currentUser.name),
      child: _ChatContent(
        chatRoomId: chatRoomId,
        currentUser: currentUser,
        otherUserId: otherUserId,
        otherUserName: otherUserName,
        otherUserPhoto: otherUserPhoto,
        isGroup: isGroup,
      ),
    );
  }
}

class _ChatContent extends StatefulWidget {
  final String chatRoomId;
  final UserModel currentUser;
  final String otherUserId;
  final String otherUserName;
  final String otherUserPhoto;
  final bool isGroup;

  const _ChatContent({
    required this.chatRoomId,
    required this.currentUser,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserPhoto,
    required this.isGroup,
  });

  @override
  State<_ChatContent> createState() => _ChatContentState();
}

class _ChatContentState extends State<_ChatContent> {
  final ItemScrollController _itemScrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener = ItemPositionsListener.create();
  final _chatService = ChatService();
  final _picker = ImagePicker();

  late Stream<List<MessageModel>> _messagesStream;
  late Stream<ChatRoomModel?> _chatRoomStream;
  late Stream<Map<String, dynamic>> _typingStream;
  late Stream<UserModel?> _userStream;

  @override
  void initState() {
    super.initState();
    _messagesStream = _chatService.getMessages(widget.chatRoomId);
    _chatRoomStream = _chatService.getChatRoom(widget.chatRoomId);
    _typingStream = _chatService.getTypingStatus(widget.chatRoomId);
    _userStream = _chatService.getUser(widget.otherUserId);
  }

  void _scrollToBottom() {
    if (_itemScrollController.isAttached) {
      _itemScrollController.scrollTo(
        index: 0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickImage(ChatProvider provider) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      await _chatService.sendImageMessage(
        roomId: widget.chatRoomId,
        senderId: widget.currentUser.uid,
        senderName: widget.currentUser.name,
        imageFile: File(picked.path),
      );
      _scrollToBottom();
    }
  }

  Future<void> _pickVideo(ChatProvider provider) async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      await _chatService.sendVideoMessage(
        roomId: widget.chatRoomId,
        senderId: widget.currentUser.uid,
        senderName: widget.currentUser.name,
        videoFile: File(picked.path),
      );
      _scrollToBottom();
    }
  }

  Future<void> _pickDocument(ChatProvider provider) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final name = result.files.single.name;
      final sizeInBytes = result.files.single.size;
      final size = sizeInBytes > 1024 * 1024 ? '${(sizeInBytes / (1024 * 1024)).toStringAsFixed(2)} MB' : '${(sizeInBytes / 1024).toStringAsFixed(2)} KB';

      await _chatService.sendDocMessage(
        roomId: widget.chatRoomId,
        senderId: widget.currentUser.uid,
        senderName: widget.currentUser.name,
        docFile: file,
        originalName: name,
        size: size,
      );
      _scrollToBottom();
    }
  }

  void _showAttachmentMenu(BuildContext context, ChatProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _attachmentItem(Icons.image, 'Image', Colors.purple, () {
                  Navigator.pop(ctx);
                  _pickImage(provider);
                }),
                _attachmentItem(Icons.videocam, 'Video', Colors.pink, () {
                  Navigator.pop(ctx);
                  _pickVideo(provider);
                }),
                _attachmentItem(Icons.insert_drive_file, 'Document', Colors.blue, () {
                  Navigator.pop(ctx);
                  _pickDocument(provider);
                }),
              ],
            ),
          ),
    );
  }

  Widget _attachmentItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }

  void _showMessageOptions(MessageModel message, bool isMe, ChatProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              if (isMe && message.type == MessageType.text && !message.isDeleted)
                ListTile(
                  leading: const Icon(Icons.edit_outlined, color: Colors.white),
                  title: Text('Edit Message', style: GoogleFonts.poppins(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(context);
                    provider.setEditingMessage(message);
                    FocusScope.of(context).requestFocus();
                  },
                ),
              if (isMe && !message.isDeleted)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: Text('Delete Message', style: GoogleFonts.poppins(color: Colors.redAccent)),
                  onTap: () async {
                    Navigator.pop(context);
                    await _chatService.deleteMessage(widget.chatRoomId, message.id);
                  },
                ),
              if (widget.isGroup)
                ListTile(
                  leading: const Icon(Icons.info_outline, color: Color(0xFF6C63FF)),
                  title: Text('Message Info', style: GoogleFonts.poppins(color: const Color(0xFF6C63FF))),
                  onTap: () {
                    Navigator.pop(context);
                    _showMessageInfo(message);
                  },
                ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _showMessageInfo(MessageModel message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder:
          (ctx) => StreamBuilder<ChatRoomModel?>(
            stream: _chatRoomStream,
            builder: (context, roomSnap) {
              final room = roomSnap.data;
              if (room == null) {
                return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF))));
              }

              final readBy = Map<String, dynamic>.from(message.readBy);
              final deliveredTo = Map<String, dynamic>.from(message.deliveredTo);
              final otherMembers = room.members.where((uid) => uid != message.senderId).toList();
              final readList = otherMembers.where((uid) => readBy.containsKey(uid)).toList();
              final deliveredList = otherMembers.where((uid) => deliveredTo.containsKey(uid) && !readBy.containsKey(uid)).toList();
              final pendingList = otherMembers.where((uid) => !deliveredTo.containsKey(uid) && !readBy.containsKey(uid)).toList();

              return DraggableScrollableSheet(
                initialChildSize: 0.6,
                minChildSize: 0.4,
                maxChildSize: 0.9,
                expand: false,
                builder:
                    (_, controller) => Column(
                      children: [
                        const SizedBox(height: 10),
                        Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                        const SizedBox(height: 12),
                        Text('Message Info', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView(
                            controller: controller,
                            children: [
                              if (readList.isNotEmpty) ...[
                                _infoSectionHeader(Icons.done_all, Colors.greenAccent, 'Read by ${readList.length}'),
                                ...readList.map((uid) => _memberStatusTile(room, uid, readBy[uid])),
                              ],
                              if (deliveredList.isNotEmpty) ...[
                                _infoSectionHeader(Icons.done_all, Colors.white54, 'Delivered to ${deliveredList.length}'),
                                ...deliveredList.map((uid) => _memberStatusTile(room, uid, deliveredTo[uid])),
                              ],
                              if (pendingList.isNotEmpty) ...[
                                _infoSectionHeader(Icons.check, Colors.white24, 'Pending (${pendingList.length})'),
                                ...pendingList.map((uid) => _memberStatusTile(room, uid, null)),
                              ],
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ],
                    ),
              );
            },
          ),
    );
  }

  Widget _infoSectionHeader(IconData icon, Color color, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 6),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.poppins(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _memberStatusTile(ChatRoomModel room, String uid, dynamic timestamp) {
    final name = room.memberNames[uid] ?? uid;
    final photo = room.memberPhotos[uid] ?? '';
    String? timeLabel;
    if (timestamp != null) {
      DateTime? dt;
      if (timestamp is String) {
        dt = DateTime.tryParse(timestamp);
      } else if (timestamp is DateTime) {
        dt = timestamp;
      }
      if (dt != null) {
        timeLabel = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
    }
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: AvatarWidget(name: name, photoUrl: photo, size: 42),
      title: Text(name, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500)),
      trailing: timeLabel != null ? Text(timeLabel, style: GoogleFonts.poppins(color: Colors.white38, fontSize: 12)) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, provider, child) {
        return GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            if (provider.showEmoji) provider.setShowEmoji(false);
          },
          child: StreamBuilder<ChatRoomModel?>(
            stream: _chatService.getChatRoom(widget.chatRoomId),
            builder: (context, roomSnapshot) {
              final room = roomSnapshot.data;
              final defaultBg = Theme.of(context).colorScheme.background;
              final bgColor = room?.backgroundHex != null ? Color(room!.backgroundHex!) : defaultBg;
              final bgColor2 = room?.backgroundHex2 != null ? Color(room!.backgroundHex2!) : null;
              final memberColors = room?.memberColors ?? {};

              return Scaffold(
                extendBodyBehindAppBar: true,
                body: Container(
                  decoration: BoxDecoration(
                    color: bgColor2 == null ? bgColor : null,
                    gradient:
                        bgColor2 != null ? LinearGradient(colors: [bgColor, bgColor2], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                  ),
                  child: Scaffold(
                    backgroundColor: Colors.transparent,
                    appBar: _buildAppBar(context, provider, room),
                    body: SafeArea(
                      child: StreamBuilder<List<MessageModel>>(
                        stream: _messagesStream,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData && snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)));
                          }
                          final messages = snapshot.data ?? [];
                          final reversedMessages = messages.reversed.toList();

                          if (messages.isNotEmpty) {
                            _chatService.markDelivered(widget.chatRoomId, widget.currentUser.uid);
                            _chatService.markAsRead(widget.chatRoomId, widget.currentUser.uid);
                          }

                          // Track search matches
                          if (provider.isSearching && provider.searchQuery.isNotEmpty) {
                            final matches = messages
                                .where((m) => m.type == MessageType.text && m.content.toLowerCase().contains(provider.searchQuery))
                                .map((m) => m.id)
                                .toList();

                            if (provider.matchIds.join(',') != matches.join(',')) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                provider.updateMatches(matches);
                              });
                            }
                          }

                          return Column(
                            children: [
                              _buildSearchToolbar(context, provider, messages),
                              Expanded(
                                child: messages.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.chat_bubble_outline, size: 64, color: Theme.of(context).colorScheme.onBackground.withOpacity(0.1)),
                                            const SizedBox(height: 16),
                                            Text(
                                              'Say hello to ${widget.otherUserName}!',
                                              style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.3)),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ScrollablePositionedList.builder(
                                        itemScrollController: _itemScrollController,
                                        itemPositionsListener: _itemPositionsListener,
                                        reverse: true,
                                        padding: const EdgeInsets.only(
                                          top: 5,
                                          left: 5,
                                          right: 5,
                                        ),
                                        itemCount: reversedMessages.length,
                                        itemBuilder: (context, index) {
                                          final msg = reversedMessages[index];
                                          final isMe = msg.senderId == widget.currentUser.uid;

                                          // For reversed list, the older message is at index + 1
                                          bool showDate = index == reversedMessages.length - 1 || !_isSameDay(reversedMessages[index + 1].timestamp, msg.timestamp);

                                          return Column(
                                            children: [
                                              if (showDate) _buildDateSeparator(msg.timestamp),
                                              GestureDetector(
                                                onLongPress: !msg.isDeleted ? () => _showMessageOptions(msg, isMe, provider) : null,
                                                child: MessageBubble(
                                                  message: msg,
                                                  isMe: isMe,
                                                  isGroup: widget.isGroup,
                                                  senderColor: memberColors[msg.senderId],
                                                  bubbleColor: room?.bubbleHex,
                                                  searchQuery: provider.searchQuery,
                                                  isCurrentMatch: provider.currentMatchId == msg.id,
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                              ),
                              StreamBuilder<Map<String, dynamic>>(
                                stream: _typingStream,
                                builder: (context, snapshot) {
                                  final typing = snapshot.data ?? {};
                                  final otherTyping = typing[widget.otherUserId] == true;

                                  if (!otherTyping) return const SizedBox.shrink();

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                    child: Row(
                                      children: [
                                        Text(
                                          '${widget.otherUserName} is typing',
                                          style: GoogleFonts.poppins(
                                            color: Theme.of(context).colorScheme.onBackground.withOpacity(0.3),
                                            fontSize: 12,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const _TypingDots(),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              _buildInputBar(context, provider),
                              if (provider.showEmoji)
                                SizedBox(
                                  height: 280,
                                  child: emoji.EmojiPicker(
                                    textEditingController: provider.messageController,
                                    config: const Config(
                                      emojiViewConfig: EmojiViewConfig(backgroundColor: Color(0xFF1E1E2E)),
                                      skinToneConfig: SkinToneConfig(),
                                      categoryViewConfig: CategoryViewConfig(backgroundColor: Color(0xFF1E1E2E), indicatorColor: Color(0xFF6C63FF)),
                                      bottomActionBarConfig: BottomActionBarConfig(backgroundColor: Color(0xFF1E1E2E), buttonColor: Color(0xFF6C63FF)),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _scrollToMatch(String? matchId, List<MessageModel> messages) {
    if (matchId == null) return;
    
    // messages from stream are Chronological (oldest first)
    // reversedMessages in UI are Reverse Chronological (newest first)
    // index in ScrollablePositionedList(reverse: true) corresponds to index in itemBuilder list (reversedMessages)
    // newest message is at index 0 (bottom)
    // oldest message is at index N (top)
    
    final reversedMessages = messages.reversed.toList();
    final index = reversedMessages.indexWhere((m) => m.id == matchId);
    
    if (index != -1 && _itemScrollController.isAttached) {
      _itemScrollController.scrollTo(
        index: index,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.5, // Center the message in viewport
      );
    }
  }

  void _startCall(BuildContext context, {required bool isVideo}) {
    final uids = [widget.currentUser.uid, widget.otherUserId]..sort();
    final callId = '${uids.join('_')}_${DateTime.now().millisecondsSinceEpoch}';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => CallScreen(
              callId: callId,
              currentUser: widget.currentUser,
              otherUserName: widget.otherUserName,
              otherUserPhoto: widget.otherUserPhoto,
              isVideo: isVideo,
              isCaller: true,
            ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, ChatProvider provider, ChatRoomModel? room) {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      titleSpacing: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new, color: Theme.of(context).colorScheme.onSurface, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      title: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (_) => GroupDetailsScreen(
                    chatRoomId: widget.chatRoomId,
                    currentUser: widget.currentUser,
                    isGroup: widget.isGroup,
                    otherUserName: widget.otherUserName,
                    otherUserPhoto: widget.otherUserPhoto,
                  ),
            ),
          );
        },
        child: Row(
          children: [
            AvatarWidget(name: widget.otherUserName, photoUrl: widget.otherUserPhoto, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUserName,
                    style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  if (!widget.isGroup)
                    StreamBuilder<UserModel?>(
                      stream: _userStream,
                      builder: (context, snapshot) {
                        final user = snapshot.data;
                        if (user == null) {
                          return Text(
                            'Offline',
                            style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11),
                          );
                        }
                        final isOnline = user.isOnline;
                        return Text(
                          isOnline ? 'Online' : 'last seen ${timeago.format(user.lastSeen)}',
                          style: GoogleFonts.poppins(
                            color: isOnline ? Colors.greenAccent : Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                            fontSize: 11,
                          ),
                        );
                      },
                    )
                  else
                    Text(
                      'Tap for group info',
                      style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.primary.withOpacity(0.7), fontSize: 11),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (!widget.isGroup) ...[
          IconButton(
            icon: Icon(Icons.videocam_outlined, color: Theme.of(context).colorScheme.onSurface),
            onPressed: () => _startCall(context, isVideo: true),
          ),
          IconButton(
            icon: Icon(Icons.phone_outlined, color: Theme.of(context).colorScheme.onSurface),
            onPressed: () => _startCall(context, isVideo: false),
          ),
        ],
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.onSurface),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (value) {
            switch (value) {
              case 'view_info':
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => GroupDetailsScreen(
                          chatRoomId: widget.chatRoomId,
                          currentUser: widget.currentUser,
                          isGroup: widget.isGroup,
                          otherUserName: widget.otherUserName,
                          otherUserPhoto: widget.otherUserPhoto,
                        ),
                  ),
                );
                break;
              case 'search':
                provider.toggleSearch();
                break;
              case 'media':
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MediaGalleryScreen(
                      roomId: widget.chatRoomId,
                      chatName: widget.otherUserName,
                      photoUrl: widget.otherUserPhoto,
                    ),
                  ),
                );
                break;
              case 'theme':
                if (room != null) {
                  ThemeCustomizationSheet.show(context, chatRoomId: widget.chatRoomId, room: room);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please wait for room data to load...')));
                }
                break;
            }
          },
          itemBuilder: (context) => _buildPopupMenuItems(context, provider),
        ),
      ],
    );
  }

  List<PopupMenuEntry<String>> _buildPopupMenuItems(BuildContext context, ChatProvider provider) {
    return [
      PopupMenuItem(
        value: 'view_info',
        child: Row(
          children: [
            Icon(Icons.person_outline, size: 20, color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 12),
            Text(widget.isGroup ? 'Group Info' : 'View Contact', style: GoogleFonts.poppins(fontSize: 14)),
          ],
        ),
      ),
      PopupMenuItem(
        value: 'search',
        child: Row(
          children: [
            Icon(Icons.search, size: 20, color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 12),
            Text('Search', style: GoogleFonts.poppins(fontSize: 14)),
          ],
        ),
      ),
      PopupMenuItem(
        value: 'media',
        child: Row(
          children: [
            Icon(Icons.perm_media_outlined, size: 20, color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 12),
            Text('Media, links, and docs', style: GoogleFonts.poppins(fontSize: 14)),
          ],
        ),
      ),
      PopupMenuItem(
        value: 'theme',
        child: Row(
          children: [
            Icon(Icons.palette_outlined, size: 20, color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 12),
            Text('Chat theme', style: GoogleFonts.poppins(fontSize: 14)),
          ],
        ),
      ),
    ];
  }

  Widget _buildInputBar(BuildContext context, ChatProvider provider) {
    return Column(
      children: [
        if (provider.editingMessage != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.transparent,
            child: Row(
              children: [
                const Icon(Icons.edit, color: Color(0xFF48CAE4), size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text('Editing message', style: GoogleFonts.poppins(color: const Color(0xFF48CAE4), fontSize: 13))),
                GestureDetector(onTap: provider.cancelEdit, child: const Icon(Icons.close, color: Colors.white54, size: 18)),
              ],
            ),
          ),
        Container(
          padding: EdgeInsets.only(left: 4, right: 12, top: 8, bottom: MediaQuery.of(context).padding.bottom + 8),
          color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.9),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: Color(0xFF6C63FF)),
                onPressed: () => _showAttachmentMenu(context, provider),
              ),
              IconButton(
                icon: Icon(provider.showEmoji ? Icons.keyboard : Icons.emoji_emotions_outlined, color: const Color(0xFF6C63FF)),
                onPressed: () {
                  FocusScope.of(context).unfocus();
                  provider.toggleEmoji();
                },
              ),
              Expanded(
                child: TextField(
                  controller: provider.messageController,
                  onTap: () {
                    if (provider.showEmoji) provider.setShowEmoji(false);
                  },
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                  maxLines: 4,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    hintStyle: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 14),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surfaceVariant,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  await provider.sendMessage(otherUserId: widget.isGroup ? null : widget.otherUserId);
                  _scrollToBottom();
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF48CAE4)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child:
                      provider.isSending
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateSeparator(DateTime date) {
    final now = DateTime.now();
    String label;
    if (_isSameDay(date, now)) {
      label = 'Today';
    } else if (_isSameDay(date, now.subtract(const Duration(days: 1)))) {
      label = 'Yesterday';
    } else {
      label = DateFormat('MMM d, y').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(color: const Color(0xFF2A2A3E), borderRadius: BorderRadius.circular(12)),
          child: Text(label, style: GoogleFonts.poppins(color: Colors.white54, fontSize: 11)),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _buildSearchToolbar(BuildContext context, ChatProvider provider, List<MessageModel> messages) {
    if (!provider.isSearching) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.9),
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.1), width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: provider.searchController,
              autofocus: true,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search in conversation...',
                hintStyle: GoogleFonts.poppins(color: Colors.white54, fontSize: 14),
                border: InputBorder.none,
                prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 20),
              ),
              onChanged: provider.setSearchQuery,
            ),
          ),
          if (provider.matchIds.isNotEmpty) ...[
            Text(
              '${provider.currentMatchIndex + 1}/${provider.matchIds.length}',
              style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12),
            ),
            IconButton(
              icon: const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 24),
              onPressed: () {
                provider.nextMatch();
                _scrollToMatch(provider.currentMatchId, messages);
              },
            ),
            IconButton(
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 24),
              onPressed: () {
                provider.prevMatch();
                _scrollToMatch(provider.currentMatchId, messages);
              },
            ),
          ],
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white54, size: 20),
            onPressed: provider.toggleSearch,
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          children: List.generate(3, (index) {
            final delay = index * 0.2;
            final val = ((_controller.value + delay) % 1.0);
            final opacity = val < 0.5 ? val * 2 : (1.0 - val) * 2;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              width: 4,
              height: 4,
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withOpacity(opacity), shape: BoxShape.circle),
            );
          }),
        );
      },
    );
  }
}
