class CallModel {
  final String id;
  final String callerId;
  final String callerName;
  final String callerPhoto;
  final String receiverId;
  final String receiverName;
  final String receiverPhoto;
  final bool isVideo;
  final String status; // 'calling', 'answered', 'ended', 'declined'
  final int duration; // connected duration in seconds
  final DateTime createdAt;

  CallModel({
    required this.id,
    required this.callerId,
    required this.callerName,
    required this.callerPhoto,
    required this.receiverId,
    required this.receiverName,
    required this.receiverPhoto,
    required this.isVideo,
    required this.status,
    this.duration = 0,
    required this.createdAt,
  });

  factory CallModel.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parsedCreatedAt = DateTime.now();
    try {
      final raw = map['createdAt'];
      if (raw is String) {
        parsedCreatedAt = DateTime.tryParse(raw) ?? DateTime.now();
      } else if (raw is DateTime) {
        parsedCreatedAt = raw;
      }
    } catch (_) {}

    return CallModel(
      id: docId,
      callerId: map['callerId'] ?? '',
      callerName: map['callerName'] ?? 'Unknown Caller',
      callerPhoto: map['callerPhoto'] ?? '',
      receiverId: map['receiverId'] ?? '',
      receiverName: map['receiverName'] ?? 'Unknown Receiver',
      receiverPhoto: map['receiverPhoto'] ?? '',
      isVideo: map['isVideo'] ?? false,
      status: map['status'] ?? 'ended',
      duration: map['duration'] ?? 0,
      createdAt: parsedCreatedAt,
    );
  }

  // Get the display name of the *other* person in this call history row
  String getOtherMemberName(String currentUserId) {
    return currentUserId == callerId ? receiverName : callerName;
  }

  // Get the display photo of the *other* person in this call history row
  String getOtherMemberPhoto(String currentUserId) {
    return currentUserId == callerId ? receiverPhoto : callerPhoto;
  }

  // Check if it was an incoming or outgoing call relative to the current user
  bool isOutgoing(String currentUserId) {
    return currentUserId == callerId;
  }

  // Determine if it was missed (incoming, but ended/declined without being answered)
  bool isMissed(String currentUserId) {
    return currentUserId == receiverId && (status != 'answered');
  }
}
