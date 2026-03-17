import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/call_service.dart';
import '../models/user_model.dart';

class CallProvider extends ChangeNotifier {
  final CallService _callService = CallService();
  final String callId;
  final UserModel currentUser;
  final String otherUserName;
  final String otherUserPhoto;
  final bool isVideo;
  final bool isCaller;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;

  bool _isMuted = false;
  bool _isSpeakerOn = true;
  bool _isCameraOff = false;
  bool _isConnected = false;
  bool _callEnded = false;
  String _statusText = 'Connecting...';
  StreamSubscription<Map<String, dynamic>>? _callSubscription;

  Timer? _durationTimer;
  int _elapsedSeconds = 0;

  CallProvider({
    required this.callId,
    required this.currentUser,
    required this.otherUserName,
    required this.otherUserPhoto,
    required this.isVideo,
    required this.isCaller,
  }) {
    _initRenderers();
  }

  bool get isMuted => _isMuted;
  bool get isSpeakerOn => _isSpeakerOn;
  bool get isCameraOff => _isCameraOff;
  bool get isConnected => _isConnected;
  bool get callEnded => _callEnded;
  String get statusText => _statusText;
  int get elapsedSeconds => _elapsedSeconds;

  String get formattedDuration {
    final h = _elapsedSeconds ~/ 3600;
    final m = (_elapsedSeconds % 3600) ~/ 60;
    final s = _elapsedSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _initRenderers() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    await _requestPermissions();
    await _startCall();
  }

  Future<void> _requestPermissions() async {
    final perms = isVideo ? [Permission.camera, Permission.microphone] : [Permission.microphone];
    await perms.request();
  }

  Future<void> _startCall() async {
    try {
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': isVideo ? {'facingMode': 'user', 'width': 640, 'height': 480} : false,
      });

      localRenderer.srcObject = _localStream;
      _statusText = isCaller ? 'Calling...' : 'Connecting...';
      notifyListeners();

      if (isCaller) {
        final uids = callId.split('_');
        final receiverId = uids.first == currentUser.uid ? uids.last : uids.first;

        _peerConnection = await _callService.createCall(
          callId: callId,
          callerId: currentUser.uid,
          callerName: currentUser.name,
          callerPhoto: currentUser.photoUrl,
          receiverId: receiverId,
          receiverName: otherUserName,
          receiverPhoto: otherUserPhoto,
          isVideo: isVideo,
          localStream: _localStream!,
          onIceCandidate: (_) {},
          onRemoteStream: _onRemoteStream,
        );
      } else {
        _peerConnection = await _callService.answerCall(
          callId: callId,
          localStream: _localStream!,
          onIceCandidate: (_) {},
          onRemoteStream: _onRemoteStream,
        );
      }

      _peerConnection?.onConnectionState = (state) {
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          _isConnected = true;
          _statusText = 'Connected';
          _startDurationTimer();
        } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          _statusText = 'Call ended';
          _endCall();
        }
        notifyListeners();
      };

      _callSubscription = _callService.listenForCall(callId).listen((data) {
        final status = data['status'];
        if (status == 'ended' && !_callEnded) {
          _endCall(remoteEnded: true);
        }
      });
    } catch (e) {
      _statusText = 'Failed: $e';
      notifyListeners();
    }
  }

  void _onRemoteStream(MediaStream stream) {
    remoteRenderer.srcObject = stream;
    _isConnected = true;
    _statusText = 'Connected';
    _startDurationTimer();
    notifyListeners();
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _elapsedSeconds = 0;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSeconds++;
      notifyListeners();
    });
  }

  Future<void> endCall({bool remoteEnded = false}) async {
    await _endCall(remoteEnded: remoteEnded);
  }

  Future<void> _endCall({bool remoteEnded = false}) async {
    if (_callEnded) return;
    _callEnded = true;
    notifyListeners();

    try {
      if (!remoteEnded) await _callService.endCall(callId, duration: _elapsedSeconds);
    } catch (_) {}

    try {
      _localStream?.getTracks().forEach((t) => t.stop());
      await _peerConnection?.close();
      await _callSubscription?.cancel();
      _durationTimer?.cancel();
    } catch (_) {}
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    _localStream?.getAudioTracks().forEach((t) => t.enabled = !_isMuted);
    notifyListeners();
  }

  void toggleCamera() {
    if (!isVideo) return;
    _isCameraOff = !_isCameraOff;
    _localStream?.getVideoTracks().forEach((t) => t.enabled = !_isCameraOff);
    notifyListeners();
  }

  void switchCamera() {
    if (!isVideo) return;
    _localStream?.getVideoTracks().forEach((t) => Helper.switchCamera(t));
    notifyListeners();
  }

  void toggleSpeaker() {
    _isSpeakerOn = !_isSpeakerOn;
    notifyListeners();
  }

  @override
  void dispose() {
    localRenderer.dispose();
    remoteRenderer.dispose();
    _durationTimer?.cancel();
    _callSubscription?.cancel();
    super.dispose();
  }
}
