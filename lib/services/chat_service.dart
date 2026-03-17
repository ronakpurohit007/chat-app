// lib/services/chat_service.dart

import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/message_model.dart';
import '../models/chat_room_model.dart';
import '../models/user_model.dart';

class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final _uuid = const Uuid();

  // Get or create a chat room between two users
  Future<ChatRoomModel> getOrCreateChatRoom(UserModel currentUser, UserModel otherUser) async {
    try {
      final ids = [currentUser.uid, otherUser.uid]..sort();
      final roomId = ids.join('_');

      final data = await _supabase.from('chat_rooms').select().eq('id', roomId).maybeSingle();

      if (data == null) {
        final room = ChatRoomModel(
          id: roomId,
          members: [currentUser.uid, otherUser.uid],
          memberNames: {currentUser.uid: currentUser.name, otherUser.uid: otherUser.name},
          memberPhotos: {currentUser.uid: currentUser.photoUrl, otherUser.uid: otherUser.photoUrl},
          lastMessageTime: DateTime.now(),
          unreadCount: {currentUser.uid: 0, otherUser.uid: 0},
        );
        await _supabase.from('chat_rooms').insert(room.toMap());
        return room;
      }

      return ChatRoomModel.fromMap(data, roomId);
    } catch (e) {
      print('ChatService.getOrCreateChatRoom error: $e');
      rethrow;
    }
  }

  // Create a new group chat
  Future<ChatRoomModel> createGroupChat({
    required String groupName,
    required List<UserModel> selectedUsers,
    required UserModel currentUser,
    String? groupPhotoUrl,
  }) async {
    final roomId = _uuid.v4();
    final List<String> memberIds = [currentUser.uid, ...selectedUsers.map((u) => u.uid)];
    final Map<String, String> memberNames = {currentUser.uid: currentUser.name};
    final Map<String, String> memberPhotos = {currentUser.uid: currentUser.photoUrl};
    final Map<String, int> unreadCounts = {currentUser.uid: 0};
    final Map<String, int> memberColors = {currentUser.uid: currentUser.color};

    for (var u in selectedUsers) {
      memberNames[u.uid] = u.name;
      memberPhotos[u.uid] = u.photoUrl;
      unreadCounts[u.uid] = 0;
      memberColors[u.uid] = u.color;
    }

    final room = ChatRoomModel(
      id: roomId,
      members: memberIds,
      memberNames: memberNames,
      memberPhotos: memberPhotos,
      lastMessageTime: DateTime.now(),
      unreadCount: unreadCounts,
      isGroup: true,
      groupName: groupName,
      groupPhoto: groupPhotoUrl,
      adminId: currentUser.uid,
      memberColors: memberColors,
    );

    try {
      await _supabase.from('chat_rooms').insert(room.toMap());
      return room;
    } catch (e) {
      print('ChatService.createGroupChat error: $e');
      rethrow;
    }
  }

  // Send a text or image message
  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String senderName,
    required String content,
    String? receiverId,
    MessageType type = MessageType.text,
    String? imageUrl,
    String? fileUrl,
    String? fileName,
    String? fileSize,
  }) async {
    final messageId = _uuid.v4();
    final message = MessageModel(
      id: messageId,
      senderId: senderId,
      senderName: senderName,
      content: content,
      type: type,
      timestamp: DateTime.now(),
      isDelivered: false,
      imageUrl: imageUrl,
      fileUrl: fileUrl,
      fileName: fileName,
      fileSize: fileSize,
      readBy: {senderId: DateTime.now().toIso8601String()},
      deliveredTo: {senderId: DateTime.now().toIso8601String()},
    );

    final msgData = message.toMap();
    msgData['chat_room_id'] = roomId;

    try {
      await _supabase.from('messages').insert(msgData);
    } catch (e) {
      print('ChatService.sendMessage error while inserting message: $e');
      rethrow;
    }

    // Update unread counts
    final roomData = await _supabase.from('chat_rooms').select().eq('id', roomId).single();
    final currentUnread = Map<String, int>.from(roomData['unread_count'] ?? {});
    final members = List<String>.from(roomData['members'] ?? []);

    for (final member in members) {
      if (member != senderId) {
        currentUnread[member] = (currentUnread[member] ?? 0) + 1;
      }
    }

    try {
      String lastMsgText = content;
      if (type == MessageType.image) lastMsgText = '📷 Image';
      if (type == MessageType.video) lastMsgText = '🎥 Video';
      if (type == MessageType.doc) lastMsgText = '📄 Document';

      await _supabase
          .from('chat_rooms')
          .update({
            'last_message': lastMsgText,
            'last_message_sender_id': senderId,
            'last_message_time': DateTime.now().toIso8601String(),
            'unread_count': currentUnread,
          })
          .eq('id', roomId);
    } catch (e) {
      print('ChatService.sendMessage error while updating room: $e');
    }
  }

  // Upload and send image
  Future<void> sendImageMessage({
    required String roomId,
    required String senderId,
    required String senderName,
    String? receiverId,
    required File imageFile,
  }) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final path = 'chat_media/$roomId/$fileName';

    await _supabase.storage.from('avatars').upload(path, imageFile);
    final imageUrl = _supabase.storage.from('avatars').getPublicUrl(path);

    await sendMessage(
      roomId: roomId,
      senderId: senderId,
      senderName: senderName,
      content: '📷 Image',
      receiverId: receiverId,
      type: MessageType.image,
      imageUrl: imageUrl,
    );
  }

  // Upload and send video
  Future<void> sendVideoMessage({
    required String roomId,
    required String senderId,
    required String senderName,
    String? receiverId,
    required File videoFile,
  }) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.mp4';
    final path = 'chat_media/$roomId/$fileName';

    await _supabase.storage.from('avatars').upload(path, videoFile);
    final videoUrl = _supabase.storage.from('avatars').getPublicUrl(path);

    await sendMessage(
      roomId: roomId,
      senderId: senderId,
      senderName: senderName,
      content: '🎥 Video',
      receiverId: receiverId,
      type: MessageType.video,
      fileUrl: videoUrl,
      fileName: fileName,
    );
  }

  // Upload and send document
  Future<void> sendDocMessage({
    required String roomId,
    required String senderId,
    required String senderName,
    String? receiverId,
    required File docFile,
    required String originalName,
    required String size,
  }) async {
    final ext = originalName.split('.').last;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final path = 'chat_media/$roomId/$fileName';

    await _supabase.storage.from('avatars').upload(path, docFile);
    final docUrl = _supabase.storage.from('avatars').getPublicUrl(path);

    await sendMessage(
      roomId: roomId,
      senderId: senderId,
      senderName: senderName,
      content: originalName,
      receiverId: receiverId,
      type: MessageType.doc,
      fileUrl: docUrl,
      fileName: originalName,
      fileSize: size,
    );
  }

  // Edit an existing message
  Future<void> editMessage(String roomId, String messageId, String newContent) async {
    await _supabase.from('messages').update({'content': newContent, 'is_edited': true}).eq('id', messageId);
  }

  // Delete an existing message
  Future<void> deleteMessage(String roomId, String messageId) async {
    await _supabase.from('messages').update({'is_deleted': true, 'content': 'This message was deleted', 'image_url': null}).eq('id', messageId);
  }

  // Stream messages in real-time
  Stream<List<MessageModel>> getMessages(String roomId) {
    if (roomId.startsWith('global_')) {
      final userId = roomId.replaceFirst('global_', '');
      // For global view, we fetch all messages where the user is a sender.
      // Ideally we would fetch all messages from all rooms the user is in, but that requires more complex queries.
      // This is a good starting point for "My Media".
      return _supabase
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('sender_id', userId)
          .order('timestamp', ascending: false)
          .map((data) => data.map((m) => MessageModel.fromMap(m, m['id'])).toList());
    }
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('chat_room_id', roomId)
        .order('timestamp', ascending: true)
        .map((data) => data.map((m) => MessageModel.fromMap(m, m['id'])).toList());
  }

  // Stream all chat rooms for a user
  Stream<List<ChatRoomModel>> getChatRooms(String userId) {
    // Note: Supabase Realtime streams do not support the .filter() method or 'cs' (contains) operator for arrays.
    // As a workaround, we fetch all rooms and filter client-side.
    // For a more efficient and secure solution, consider implementing Row Level Security (RLS) on the 'chat_rooms' table.
    return _supabase.from('chat_rooms').stream(primaryKey: ['id']).map((data) {
      final rooms = data.where((r) => (r['members'] as List).contains(userId)).map((r) => ChatRoomModel.fromMap(r, r['id'])).toList();
      rooms.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
      return rooms;
    });
  }

  // Mark messages as read
  Future<void> markAsRead(String roomId, String userId) async {
    await _supabase.rpc('reset_unread_count', params: {'room_id': roomId, 'user_id': userId});

    // In a real app, this might be better as a server-side function to avoid complex client-side JSON updates
    // For now, let's update is_read and read_by for messages not sent by userId
    await _supabase.from('messages').update({'is_read': true}).eq('chat_room_id', roomId).neq('sender_id', userId).eq('is_read', false);
  }

  // Mark messages as delivered
  Future<void> markDelivered(String roomId, String userId) async {
    await _supabase.from('messages').update({'is_delivered': true}).eq('chat_room_id', roomId).neq('sender_id', userId).eq('is_delivered', false);
  }

  // Stream all users
  Stream<List<UserModel>> getAllUsers(String currentUserId) {
    return _supabase.from('users').stream(primaryKey: ['id']).neq('id', currentUserId).map((data) => data.map((u) => UserModel.fromMap(u)).toList());
  }

  // Get single user stream
  Stream<UserModel?> getUser(String uid) {
    if (uid.isEmpty) return Stream.value(null);
    return _supabase.from('users').stream(primaryKey: ['id']).eq('id', uid).map((data) {
      if (data.isEmpty) return null;
      return UserModel.fromMap(data.first);
    });
  }

  // Update typing status
  Future<void> setTyping(String roomId, String userId, bool isTyping) async {
    final roomData = await _supabase.from('chat_rooms').select('typing').eq('id', roomId).single();
    final typing = Map<String, dynamic>.from(roomData['typing'] ?? {});
    typing[userId] = isTyping;
    await _supabase.from('chat_rooms').update({'typing': typing}).eq('id', roomId);
  }

  // Stream typing status
  Stream<Map<String, dynamic>> getTypingStatus(String roomId) {
    return _supabase.from('chat_rooms').stream(primaryKey: ['id']).eq('id', roomId).map((data) {
      if (data.isEmpty) return {};
      return Map<String, dynamic>.from(data.first['typing'] ?? {});
    });
  }

  Stream<ChatRoomModel?> getChatRoom(String roomId) {
    return _supabase.from('chat_rooms').stream(primaryKey: ['id']).eq('id', roomId).map((data) {
      if (data.isEmpty) return null;
      return ChatRoomModel.fromMap(data.first, roomId);
    });
  }

  Future<void> clearChat(String roomId) async {
    await _supabase.from('messages').delete().eq('chat_room_id', roomId);
    await _supabase.from('chat_rooms').update({'last_message': '', 'last_message_time': DateTime.now().toIso8601String()}).eq('id', roomId);
  }

  Future<void> removeMember(String roomId, String memberId) async {
    // This requires complex array manipulation, might be better as an RPC
    final roomData = await _supabase.from('chat_rooms').select().eq('id', roomId).single();
    final members = List<String>.from(roomData['members']);
    members.remove(memberId);

    final memberNames = Map<String, String>.from(roomData['member_names']);
    memberNames.remove(memberId);

    final memberPhotos = Map<String, String>.from(roomData['member_photos']);
    memberPhotos.remove(memberId);

    await _supabase.from('chat_rooms').update({'members': members, 'member_names': memberNames, 'member_photos': memberPhotos}).eq('id', roomId);
  }

  Future<void> leaveGroup(String roomId, String userId) async {
    await removeMember(roomId, userId);
  }

  Future<void> addMember(String roomId, UserModel newMember) async {
    final roomData = await _supabase.from('chat_rooms').select().eq('id', roomId).single();
    final members = List<String>.from(roomData['members']);
    if (!members.contains(newMember.uid)) {
      members.add(newMember.uid);

      final memberNames = Map<String, String>.from(roomData['member_names']);
      memberNames[newMember.uid] = newMember.name;

      final memberPhotos = Map<String, String>.from(roomData['member_photos']);
      memberPhotos[newMember.uid] = newMember.photoUrl;

      await _supabase.from('chat_rooms').update({'members': members, 'member_names': memberNames, 'member_photos': memberPhotos}).eq('id', roomId);
    }
  }

  Future<void> updateChatTheme({required String roomId, int? backgroundHex, int? backgroundHex2, int? bubbleHex}) async {
    final data = <String, dynamic>{};
    if (backgroundHex != null) data['background_hex'] = backgroundHex;
    if (backgroundHex2 != null) data['background_hex2'] = backgroundHex2;
    if (bubbleHex != null) data['bubble_hex'] = bubbleHex;
    if (data.isNotEmpty) {
      await _supabase.from('chat_rooms').update(data).eq('id', roomId);
    }
  }

  Future<void> toggleFavorite(String roomId, String userId, bool isFavorite) async {
    final roomData = await _supabase.from('chat_rooms').select('favorites').eq('id', roomId).single();
    final List<String> favorites = List<String>.from(roomData['favorites'] ?? []);

    if (isFavorite) {
      if (!favorites.contains(userId)) {
        favorites.add(userId);
      }
    } else {
      favorites.remove(userId);
    }

    await _supabase.from('chat_rooms').update({'favorites': favorites}).eq('id', roomId);
  }
}
