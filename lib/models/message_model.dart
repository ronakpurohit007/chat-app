// lib/models/message_model.dart

enum MessageType { text, image, video, doc, link, emoji }

class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final bool isDelivered;
  final bool isRead;
  final bool isEdited;
  final bool isDeleted;
  final String? imageUrl;
  final String? fileUrl;
  final String? fileName;
  final String? fileSize;
  // Per-user status maps (for group chats)
  final Map<String, dynamic> readBy;       // {uid: ISO String}
  final Map<String, dynamic> deliveredTo;  // {uid: ISO String}

  MessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.type,
    required this.timestamp,
    this.isDelivered = false,
    this.isRead = false,
    this.isEdited = false,
    this.isDeleted = false,
    this.imageUrl,
    this.fileUrl,
    this.fileName,
    this.fileSize,
    this.readBy = const {},
    this.deliveredTo = const {},
  });

  factory MessageModel.fromMap(Map<String, dynamic> map, String id) {
    return MessageModel(
      id: id,
      senderId: map['sender_id'] ?? map['senderId'] ?? '',
      senderName: map['sender_name'] ?? map['senderName'] ?? '',
      content: map['content'] ?? '',
      type: MessageType.values.firstWhere((e) => e.name == (map['type'] ?? 'text'), orElse: () => MessageType.text),
      timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
      isDelivered: map['is_delivered'] ?? map['isDelivered'] ?? false,
      isRead: map['is_read'] ?? map['isRead'] ?? false,
      isEdited: map['is_edited'] ?? map['isEdited'] ?? false,
      isDeleted: map['is_deleted'] ?? map['isDeleted'] ?? false,
      imageUrl: map['image_url'] ?? map['imageUrl'],
      fileUrl: map['file_url'] ?? map['fileUrl'],
      fileName: map['file_name'] ?? map['fileName'],
      fileSize: map['file_size'] ?? map['fileSize'],
      readBy: Map<String, dynamic>.from(map['read_by'] ?? map['readBy'] ?? {}),
      deliveredTo: Map<String, dynamic>.from(map['delivered_to'] ?? map['deliveredTo'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender_id': senderId,
      'sender_name': senderName,
      'content': content,
      'type': type.name,
      'timestamp': timestamp.toIso8601String(),
      'is_delivered': isDelivered,
      'is_read': isRead,
      'is_edited': isEdited,
      'is_deleted': isDeleted,
      if (imageUrl != null) 'image_url': imageUrl,
      if (fileUrl != null) 'file_url': fileUrl,
      if (fileName != null) 'file_name': fileName,
      if (fileSize != null) 'file_size': fileSize,
      'read_by': readBy,
      'delivered_to': deliveredTo,
    };
  }
}
