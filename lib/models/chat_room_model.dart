// lib/models/chat_room_model.dart

class ChatRoomModel {
  final String id;
  final List<String> members;
  final Map<String, String> memberNames;
  final Map<String, String> memberPhotos;
  final String lastMessage;
  final String lastMessageSenderId;
  final DateTime lastMessageTime;
  final Map<String, int> unreadCount;

  // Group chat specific
  final bool isGroup;
  final String? groupName;
  final String? groupPhoto;
  final String? adminId;
  final Map<String, int> memberColors; // {uid: hexColor}
  final int? backgroundHex;
  final int? backgroundHex2;
  final int? bubbleHex;
  final List<String> favorites; // [uid]

  ChatRoomModel({
    required this.id,
    required this.members,
    required this.memberNames,
    required this.memberPhotos,
    this.lastMessage = '',
    this.lastMessageSenderId = '',
    required this.lastMessageTime,
    required this.unreadCount,
    this.isGroup = false,
    this.groupName,
    this.groupPhoto,
    this.adminId,
    this.memberColors = const {},
    this.backgroundHex,
    this.backgroundHex2,
    this.bubbleHex,
    this.favorites = const [],
  });

  factory ChatRoomModel.fromMap(Map<String, dynamic> map, String id) {
    return ChatRoomModel(
      id: id,
      members: (map['members'] is List) ? (map['members'] as List).map((m) => m.toString()).toList() : [],
      memberNames: Map<String, String>.from(map['member_names'] ?? map['memberNames'] ?? {}),
      memberPhotos: Map<String, String>.from(map['member_photos'] ?? map['memberPhotos'] ?? {}),
      lastMessage: map['last_message'] ?? map['lastMessage'] ?? '',
      lastMessageSenderId: map['last_message_sender_id'] ?? map['lastMessageSenderId'] ?? '',
      lastMessageTime:
          map['last_message_time'] != null
              ? DateTime.parse(map['last_message_time'])
              : (map['lastMessageTime'] != null ? DateTime.parse(map['lastMessageTime']) : DateTime.now()),
      unreadCount:
          (map['unread_count'] is Map)
              ? (map['unread_count'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt()))
              : (map['unreadCount'] is Map ? (map['unreadCount'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt())) : {}),
      isGroup: map['is_group'] ?? map['isGroup'] ?? false,
      groupName: map['group_name'] ?? map['groupName'],
      groupPhoto: map['group_photo'] ?? map['groupPhoto'],
      adminId: map['admin_id'] ?? map['adminId'],
      memberColors:
          (map['member_colors'] is Map)
              ? (map['member_colors'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt()))
              : (map['memberColors'] is Map ? (map['memberColors'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt())) : {}),
      backgroundHex: map['background_hex'] ?? map['backgroundHex'],
      backgroundHex2: map['background_hex2'] ?? map['backgroundHex2'],
      bubbleHex: map['bubble_hex'] ?? map['bubbleHex'],
      favorites: List<String>.from(map['favorites'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'members': members,
      'member_names': memberNames,
      'member_photos': memberPhotos,
      'last_message': lastMessage,
      'last_message_sender_id': lastMessageSenderId,
      'last_message_time': lastMessageTime.toIso8601String(),
      'unread_count': unreadCount,
      'is_group': isGroup,
      if (groupName != null) 'group_name': groupName,
      if (groupPhoto != null) 'group_photo': groupPhoto,
      if (adminId != null) 'admin_id': adminId,
      if (memberColors.isNotEmpty) 'member_colors': memberColors,
      if (backgroundHex != null) 'background_hex': backgroundHex,
      if (backgroundHex2 != null) 'background_hex2': backgroundHex2,
      if (bubbleHex != null) 'bubble_hex': bubbleHex,
      'favorites': favorites,
    };
  }

  String getOtherMemberId(String currentUserId) {
    return members.firstWhere((id) => id != currentUserId, orElse: () => '');
  }

  String getOtherMemberName(String currentUserId) {
    if (isGroup && groupName != null && groupName!.isNotEmpty) {
      return groupName!;
    }
    final otherId = getOtherMemberId(currentUserId);
    final name = memberNames[otherId] ?? '';
    if (name.trim().isNotEmpty) return name;
    return isGroup ? 'Unnamed Group' : 'User';
  }

  String getOtherMemberPhoto(String currentUserId) {
    if (isGroup && groupPhoto != null && groupPhoto!.isNotEmpty) {
      return groupPhoto!;
    }
    final otherId = getOtherMemberId(currentUserId);
    return memberPhotos[otherId] ?? '';
  }

  ChatRoomModel copyWith({
    String? id,
    List<String>? members,
    Map<String, String>? memberNames,
    Map<String, String>? memberPhotos,
    String? lastMessage,
    String? lastMessageSenderId,
    DateTime? lastMessageTime,
    Map<String, int>? unreadCount,
    bool? isGroup,
    String? groupName,
    String? groupPhoto,
    String? adminId,
    Map<String, int>? memberColors,
    int? backgroundHex,
    int? backgroundHex2,
    int? bubbleHex,
    List<String>? favorites,
  }) {
    return ChatRoomModel(
      id: id ?? this.id,
      members: members ?? this.members,
      memberNames: memberNames ?? this.memberNames,
      memberPhotos: memberPhotos ?? this.memberPhotos,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isGroup: isGroup ?? this.isGroup,
      groupName: groupName ?? this.groupName,
      groupPhoto: groupPhoto ?? this.groupPhoto,
      adminId: adminId ?? this.adminId,
      memberColors: memberColors ?? this.memberColors,
      backgroundHex: backgroundHex ?? this.backgroundHex,
      backgroundHex2: backgroundHex2 ?? this.backgroundHex2,
      bubbleHex: bubbleHex ?? this.bubbleHex,
      favorites: favorites ?? this.favorites,
    );
  }
}
