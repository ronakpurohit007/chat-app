import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/user_model.dart';
import '../services/call_service.dart';
import '../services/chat_service.dart';
import '../services/auth_service.dart';
import '../screens/call_screen.dart';

class IncomingCallListener extends StatefulWidget {
  final Widget child;
  final String currentUserId;

  const IncomingCallListener({super.key, required this.child, required this.currentUserId});

  @override
  State<IncomingCallListener> createState() => _IncomingCallListenerState();
}

class _IncomingCallListenerState extends State<IncomingCallListener> {
  final _callService = CallService();
  final _chatService = ChatService();
  StreamSubscription<List<Map<String, dynamic>>>? _callSubscription;
  bool _isShowingDialog = false;
  String? _activeIncomingCallId;

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  void _startListening() {
    _callSubscription = _callService.listenForIncomingCalls(widget.currentUserId).listen((calls) {
      if (calls.isNotEmpty) {
        final callData = calls.first;
        final callId = callData['id'] as String;

        if (callData['status'] == 'calling' && !_isShowingDialog && _activeIncomingCallId != callId) {
          _activeIncomingCallId = callId;
          final isVideo = callData['is_video'] == true;
          _showIncomingCallDialog(callId, callData['caller_id'], isVideo);
        }
      } else {
        // If the call document is removed or status changed from 'calling', hide dialog if showing
        if (_isShowingDialog) {
          Navigator.of(context, rootNavigator: true).pop();
          _isShowingDialog = false;
          _activeIncomingCallId = null;
        }
      }
    });
  }

  Future<void> _showIncomingCallDialog(String callId, String callerId, bool isVideo) async {
    _isShowingDialog = true;

    // Fetch caller AND current user info
    UserModel? caller;
    UserModel? currentUser;
    try {
      final users = await _chatService.getAllUsers(widget.currentUserId).first;
      caller = users.firstWhere((u) => u.uid == callerId);
      currentUser = await AuthService().getCurrentUserData();
    } catch (_) {}

    if (currentUser == null) return; // Cannot join call without active User context

    final callerName = caller?.name ?? "Someone";
    final callerPhoto = caller?.photoUrl ?? "";

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(isVideo ? Icons.videocam : Icons.call, color: const Color(0xFF6C63FF), size: 20),
              const SizedBox(width: 8),
              Text(
                isVideo ? 'Incoming Video Call' : 'Incoming Voice Call',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (callerPhoto.isNotEmpty)
                CircleAvatar(radius: 30, backgroundImage: NetworkImage(callerPhoto))
              else
                const CircleAvatar(radius: 30, backgroundColor: Color(0xFF6C63FF), child: Icon(Icons.person, color: Colors.white, size: 30)),
              const SizedBox(height: 16),
              Text('$callerName is calling you', textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7))),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () {
                _callService.endCall(callId);
                Navigator.of(context).pop();
              },
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              child: Text('Decline', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => CallScreen(
                          callId: callId,
                          currentUser: currentUser!,
                          otherUserName: callerName,
                          otherUserPhoto: callerPhoto,
                          isVideo: isVideo,  // ← read from Firestore, not hardcoded
                          isCaller: false,
                        ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: Text('Accept', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    ).then((_) {
      _isShowingDialog = false;
      _activeIncomingCallId = null;
    });
  }

  @override
  void dispose() {
    _callSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
