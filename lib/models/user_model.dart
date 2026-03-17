import 'package:supabase_flutter/supabase_flutter.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String photoUrl;
  final String bio;
  final bool isOnline;
  final DateTime lastSeen;
  final String? fcmToken;
  final int color;

  UserModel({
    required this.uid,
    required this.name,
    this.email = '',
    this.photoUrl = '',
    this.bio = '',
    this.isOnline = false,
    required this.lastSeen,
    this.fcmToken,
    this.color = 0xFF6C63FF,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photo_url'] ?? '',
      bio: map['bio'] ?? '',
      isOnline: map['is_online'] ?? false,
      lastSeen: map['last_seen'] != null ? DateTime.parse(map['last_seen']) : DateTime.now(),
      fcmToken: map['fcm_token'],
      color: map['color'] != null ? (map['color'] is int ? map['color'] : int.tryParse(map['color'].toString()) ?? 0xFF6C63FF) : 0xFF6C63FF,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'name': name,
      'email': email,
      'photo_url': photoUrl,
      'bio': bio,
      'is_online': isOnline,
      'last_seen': lastSeen.toIso8601String(),
      if (fcmToken != null) 'fcm_token': fcmToken,
      'color': color,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? photoUrl,
    String? bio,
    bool? isOnline,
    DateTime? lastSeen,
    String? fcmToken,
    int? color,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      fcmToken: fcmToken ?? this.fcmToken,
      color: color ?? this.color,
    );
  }
}
