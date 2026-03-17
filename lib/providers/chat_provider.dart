import 'dart:io';
import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  final String chatRoomId;
  final String currentUserId;
  final String currentUserName;

  bool _showEmoji = false;
  bool _isSending = false;
  MessageModel? _editingMessage;
  final TextEditingController messageController = TextEditingController();
  
  // Search State
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController searchController = TextEditingController();
  List<String> _matchIds = [];
  int _currentMatchIndex = -1;

  ChatProvider({
    required this.chatRoomId,
    required this.currentUserId,
    required this.currentUserName,
  }) {
    // Mark messages as delivered + read when opening chat
    _chatService.markDelivered(chatRoomId, currentUserId);
    _chatService.markAsRead(chatRoomId, currentUserId);

    // Update typing status whenever text changes
    messageController.addListener(_onMessageChanged);
  }

  bool get showEmoji => _showEmoji;
  bool get isSending => _isSending;
  MessageModel? get editingMessage => _editingMessage;

  void _onMessageChanged() {
    _chatService.setTyping(chatRoomId, currentUserId, messageController.text.isNotEmpty);
  }

  void toggleEmoji() {
    _showEmoji = !_showEmoji;
    notifyListeners();
  }

  void setShowEmoji(bool show) {
    _showEmoji = show;
    notifyListeners();
  }

  // Search Methods
  bool get isSearching => _isSearching;
  String get searchQuery => _searchQuery;

  void toggleSearch() {
    _isSearching = !_isSearching;
    if (!_isSearching) {
      _searchQuery = '';
      searchController.clear();
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query.toLowerCase();
    notifyListeners();
  }

  // Search Navigation
  List<String> get matchIds => _matchIds;
  int get currentMatchIndex => _currentMatchIndex;
  
  String? get currentMatchId => 
      (_currentMatchIndex >= 0 && _currentMatchIndex < _matchIds.length) 
      ? _matchIds[_currentMatchIndex] 
      : null;

  void updateMatches(List<String> ids) {
    _matchIds = ids;
    if (_matchIds.isEmpty) {
      _currentMatchIndex = -1;
    } else if (_currentMatchIndex == -1 || _currentMatchIndex >= _matchIds.length) {
      _currentMatchIndex = _matchIds.length - 1; // Start from the latest match (bottom in chat)
    }
    notifyListeners();
  }

  void nextMatch() {
    if (_matchIds.isEmpty) return;
    _currentMatchIndex = (_currentMatchIndex - 1 + _matchIds.length) % _matchIds.length;
    notifyListeners();
  }

  void prevMatch() {
    if (_matchIds.isEmpty) return;
    _currentMatchIndex = (_currentMatchIndex + 1) % _matchIds.length;
    notifyListeners();
  }

  @override
  void dispose() {
    messageController.removeListener(_onMessageChanged);
    messageController.dispose();
    searchController.dispose();
    _chatService.setTyping(chatRoomId, currentUserId, false);
    super.dispose();
  }

  Future<void> sendMessage({required String? otherUserId}) async {
    final text = messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    messageController.clear();
    _isSending = true;
    notifyListeners();

    try {
      if (_editingMessage != null) {
        await _chatService.editMessage(chatRoomId, _editingMessage!.id, text);
        _editingMessage = null;
      } else {
        await _chatService.sendMessage(
          roomId: chatRoomId,
          senderId: currentUserId,
          senderName: currentUserName,
          content: text,
          receiverId: otherUserId ?? '',
        );
      }
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<void> sendImage({required File imageFile, String? otherUserId}) async {
    if (_isSending) return;
    _isSending = true;
    notifyListeners();

    try {
      await _chatService.sendImageMessage(
        roomId: chatRoomId,
        senderId: currentUserId,
        senderName: currentUserName,
        receiverId: otherUserId,
        imageFile: imageFile,
      );
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  void setEditingMessage(MessageModel? message) {
    _editingMessage = message;
    if (message != null) {
      messageController.text = message.content;
    }
    notifyListeners();
  }

  void cancelEdit() {
    _editingMessage = null;
    messageController.clear();
    notifyListeners();
  }
}
