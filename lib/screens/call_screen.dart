// lib/screens/call_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/call_provider.dart';
import '../widgets/avatar_widget.dart';

class CallScreen extends StatelessWidget {
  final String callId;
  final UserModel currentUser;
  final String otherUserName;
  final String otherUserPhoto;
  final bool isVideo;
  final bool isCaller;

  const CallScreen({
    super.key,
    required this.callId,
    required this.currentUser,
    required this.otherUserName,
    required this.otherUserPhoto,
    required this.isVideo,
    required this.isCaller,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create:
          (_) => CallProvider(
            callId: callId,
            currentUser: currentUser,
            otherUserName: otherUserName,
            otherUserPhoto: otherUserPhoto,
            isVideo: isVideo,
            isCaller: isCaller,
          ),
      child: _CallContent(
        callId: callId,
        currentUser: currentUser,
        otherUserName: otherUserName,
        otherUserPhoto: otherUserPhoto,
        isVideo: isVideo,
        isCaller: isCaller,
      ),
    );
  }
}

class _CallContent extends StatefulWidget {
  final String callId;
  final UserModel currentUser;
  final String otherUserName;
  final String otherUserPhoto;
  final bool isVideo;
  final bool isCaller;

  const _CallContent({
    required this.callId,
    required this.currentUser,
    required this.otherUserName,
    required this.otherUserPhoto,
    required this.isVideo,
    required this.isCaller,
  });

  @override
  State<_CallContent> createState() => _CallContentState();
}

class _CallContentState extends State<_CallContent> {
  @override
  Widget build(BuildContext context) {
    return Consumer<CallProvider>(
      builder: (context, provider, child) {
        // Automatically pop when call ends
        if (provider.callEnded) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.canPop(context)) Navigator.pop(context);
          });
        }

        return Scaffold(body: widget.isVideo ? _buildVideoUI(context, provider) : _buildVoiceUI(context, provider));
      },
    );
  }

  // ─── Video Call UI ─────────────────────────────────────────────────────────
  Widget _buildVideoUI(BuildContext context, CallProvider provider) {
    return Stack(
      children: [
        // Remote (full screen)
        Positioned.fill(
          child:
              provider.isConnected
                  ? RTCVideoView(provider.remoteRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                  : _buildWaitingBackground(provider),
        ),

        // Local (picture-in-picture)
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          right: 16,
          child: GestureDetector(
            onTap: provider.switchCamera,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 110,
                height: 150,
                child:
                    provider.isCameraOff
                        ? Container(color: Colors.black87, child: const Icon(Icons.videocam_off, color: Colors.white54))
                        : RTCVideoView(provider.localRenderer, mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
              ),
            ),
          ),
        ),

        // Status / timer overlay at top
        Positioned(
          top: MediaQuery.of(context).padding.top + 80,
          left: 0,
          right: 0,
          child: Center(
            child:
                provider.isConnected
                    ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        provider.formattedDuration,
                        style: GoogleFonts.poppins(color: Colors.greenAccent, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    )
                    : Text(provider.statusText, style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
          ),
        ),

        // Controls at bottom
        Positioned(bottom: 40, left: 0, right: 0, child: _buildControls(context, provider, isVideo: true)),
      ],
    );
  }

  // ─── Voice Call UI ─────────────────────────────────────────────────────────
  Widget _buildVoiceUI(BuildContext context, CallProvider provider) {
    return Column(
      children: [
        SizedBox(height: MediaQuery.of(context).padding.top + 60),
        AvatarWidget(name: widget.otherUserName, photoUrl: widget.otherUserPhoto, size: 120),
        const SizedBox(height: 20),
        Text(widget.otherUserName, style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (provider.isConnected)
          Text(
            provider.formattedDuration,
            style: GoogleFonts.poppins(color: Colors.green, fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: 1.2),
          )
        else
          Text(provider.statusText, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 15)),
        const Spacer(),
        _buildControls(context, provider, isVideo: false),
        const SizedBox(height: 60),
      ],
    );
  }

  Widget _buildWaitingBackground(CallProvider provider) {
    return Container(
      color: Colors.black87,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AvatarWidget(name: widget.otherUserName, photoUrl: widget.otherUserPhoto, size: 100),
          const SizedBox(height: 16),
          Text(widget.otherUserName, style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(provider.statusText, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildControls(BuildContext context, CallProvider provider, {required bool isVideo}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Mute
          _controlBtn(
            context,
            icon: provider.isMuted ? Icons.mic_off : Icons.mic,
            label: provider.isMuted ? 'Unmute' : 'Mute',
            color: provider.isMuted ? Colors.redAccent : (isVideo ? Colors.white24 : Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
            onTap: provider.toggleMute,
          ),

          // End call
          _controlBtn(context, icon: Icons.call_end, label: 'End', color: Colors.redAccent, size: 64, iconSize: 30, onTap: provider.endCall),

          // Camera toggle (video) OR speaker toggle (voice)
          if (isVideo)
            _controlBtn(
              context,
              icon: provider.isCameraOff ? Icons.videocam_off : Icons.videocam,
              label: provider.isCameraOff ? 'Show' : 'Camera',
              color: provider.isCameraOff ? Colors.redAccent : Colors.white24,
              onTap: provider.toggleCamera,
            )
          else
            _controlBtn(
              context,
              icon: provider.isSpeakerOn ? Icons.volume_up : Icons.volume_off,
              label: 'Speaker',
              color: provider.isSpeakerOn ? const Color(0xFF6C63FF) : Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
              onTap: provider.toggleSpeaker,
            ),
        ],
      ),
    );
  }

  Widget _controlBtn(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    double size = 56,
    double iconSize = 24,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: iconSize),
          ),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 11)),
        ],
      ),
    );
  }
}
