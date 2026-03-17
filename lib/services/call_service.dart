// lib/services/call_service.dart

import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class CallService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static const Map<String, dynamic> _iceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
    ],
  };

  Future<RTCPeerConnection> createCall({
    required String callId,
    required String callerId,
    required String callerName,
    required String callerPhoto,
    required String receiverId,
    required String receiverName,
    required String receiverPhoto,
    required bool isVideo,
    required MediaStream localStream,
    required Function(RTCIceCandidate) onIceCandidate,
    required Function(MediaStream) onRemoteStream,
  }) async {
    final pc = await createPeerConnection(_iceServers);

    localStream.getTracks().forEach((track) => pc.addTrack(track, localStream));

    pc.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        _supabase.from('call_candidates').insert({
          'call_id': callId,
          'user_id': callerId,
          'candidate': candidate.toMap(),
        }).then((_) => onIceCandidate(candidate));
      }
    };

    pc.onTrack = (event) {
      if (event.streams.isNotEmpty) onRemoteStream(event.streams[0]);
    };

    final offer = await pc.createOffer();
    await pc.setLocalDescription(offer);

    await _supabase.from('calls').insert({
      'id': callId,
      'offer': {'type': offer.type, 'sdp': offer.sdp},
      'caller_id': callerId,
      'caller_name': callerName,
      'caller_photo': callerPhoto,
      'receiver_id': receiverId,
      'receiver_name': receiverName,
      'receiver_photo': receiverPhoto,
      'is_video': isVideo,
      'members': [callerId, receiverId],
      'status': 'calling',
      'created_at': DateTime.now().toIso8601String(),
    });

    _supabase.from('calls').stream(primaryKey: ['id']).eq('id', callId).listen((data) async {
      if (data.isEmpty) return;
      final callData = data.first;
      if (pc.signalingState != RTCSignalingState.RTCSignalingStateStable) {
        final answer = callData['answer'];
        if (answer != null) {
          await pc.setRemoteDescription(RTCSessionDescription(answer['sdp'], answer['type']));
        }
      }
    });

    _supabase.from('call_candidates').stream(primaryKey: ['id']).eq('call_id', callId).listen((data) {
      for (final candidateData in data) {
        if (candidateData['user_id'] != callerId) {
          final cand = candidateData['candidate'];
          pc.addCandidate(RTCIceCandidate(cand['candidate'], cand['sdpMid'], cand['sdpMLineIndex']));
        }
      }
    });

    return pc;
  }

  Future<RTCPeerConnection> answerCall({
    required String callId,
    required MediaStream localStream,
    required Function(RTCIceCandidate) onIceCandidate,
    required Function(MediaStream) onRemoteStream,
  }) async {
    final callData = await _supabase.from('calls').select().eq('id', callId).single();
    final offerData = callData['offer'];
    final myId = _supabase.auth.currentUser!.id;

    final pc = await createPeerConnection(_iceServers);
    localStream.getTracks().forEach((track) => pc.addTrack(track, localStream));

    pc.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        _supabase.from('call_candidates').insert({
          'call_id': callId,
          'user_id': myId,
          'candidate': candidate.toMap(),
        }).then((_) => onIceCandidate(candidate));
      }
    };

    pc.onTrack = (event) {
      if (event.streams.isNotEmpty) onRemoteStream(event.streams[0]);
    };

    await pc.setRemoteDescription(RTCSessionDescription(offerData['sdp'], offerData['type']));
    final answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);

    await _supabase.from('calls').update({
      'answer': {'type': answer.type, 'sdp': answer.sdp},
      'status': 'answered',
    }).eq('id', callId);

    _supabase.from('call_candidates').stream(primaryKey: ['id']).eq('call_id', callId).listen((data) {
      for (final candidateData in data) {
        if (candidateData['user_id'] != myId) {
          final cand = candidateData['candidate'];
          pc.addCandidate(RTCIceCandidate(cand['candidate'], cand['sdpMid'], cand['sdpMLineIndex']));
        }
      }
    });

    return pc;
  }

  Future<void> endCall(String callId, {int duration = 0}) async {
    await _supabase.from('calls').update({
      'status': 'ended',
      'duration': duration,
    }).eq('id', callId);
  }

  Stream<Map<String, dynamic>> listenForCall(String callId) {
    return _supabase.from('calls').stream(primaryKey: ['id']).eq('id', callId).map((data) => data.isEmpty ? {} : data.first);
  }

  Stream<List<Map<String, dynamic>>> listenForIncomingCalls(String myUid) {
    return _supabase.from('calls').stream(primaryKey: ['id']).eq('receiver_id', myUid).map((data) {
      return data.where((call) => call['status'] == 'calling').toList();
    });
  }

  Stream<List<Map<String, dynamic>>> getCallHistory(String myUid) {
    return _supabase.from('calls').stream(primaryKey: ['id']).map((data) {
      final list = data.where((call) {
        final members = call['members'] as List?;
        return members != null && members.contains(myUid);
      }).toList();
      list.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));
      return list;
    });
  }
}
