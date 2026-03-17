// lib/widgets/message_bubble.dart

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/message_model.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final bool isGroup;
  final int? senderColor; // Optional custom color for the sender
  final int? bubbleColor; // Optional room-wide bubble override
  final String searchQuery; // Searched text to highlight
  final bool isCurrentMatch; // Whether this bubble is the currently focused match

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.isGroup = false,
    this.senderColor,
    this.bubbleColor,
    this.searchQuery = '',
    this.isCurrentMatch = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
              decoration: BoxDecoration(
                gradient:
                    isMe
                        ? LinearGradient(
                          colors: [Color(bubbleColor ?? senderColor ?? 0xFF6C63FF), Color(bubbleColor ?? senderColor ?? 0xFF6C63FF).withOpacity(0.8)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                        : null,
                color: isMe ? null : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(22),
                  topRight: const Radius.circular(22),
                  bottomLeft: Radius.circular(isMe ? 22 : 6),
                  bottomRight: Radius.circular(isMe ? 6 : 22),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: _buildContent(context),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (message.isDeleted) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.block, color: isMe ? Colors.white70 : Theme.of(context).colorScheme.onSurface.withOpacity(0.38), size: 16),
            const SizedBox(width: 8),
            Text(
              'This message was deleted',
              style: GoogleFonts.poppins(
                color: isMe ? Colors.white70 : Theme.of(context).colorScheme.onSurface.withOpacity(0.54),
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      );
    }
    switch (message.type) {
      case MessageType.image:
        return _buildImageMessage(context);
      case MessageType.video:
        return _buildVideoMessage(context);
      case MessageType.doc:
        return _buildDocMessage(context);
      default:
        return _buildTextMessage(context);
    }
  }

  Widget _buildVideoMessage(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(18),
        topRight: const Radius.circular(18),
        bottomLeft: Radius.circular(isMe ? 18 : 4),
        bottomRight: Radius.circular(isMe ? 4 : 18),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 220,
            height: 160,
            color: Colors.black87,
            child: const Icon(Icons.videocam, color: Colors.white24, size: 48),
          ),
          const Icon(Icons.play_circle_fill, color: Colors.white70, size: 50),
          Positioned(
            bottom: 6,
            right: 10,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('h:mm a').format(message.timestamp),
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 10, shadows: [const Shadow(color: Colors.black, blurRadius: 4)]),
                ),
                if (isMe) ...[const SizedBox(width: 4), _buildTick(context, shadow: true)],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocMessage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: (isMe ? Colors.white24 : Colors.blue.withOpacity(0.1)), borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.insert_drive_file, color: isMe ? Colors.white : Colors.blue, size: 24),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.fileName ?? 'Document',
                      style: GoogleFonts.poppins(color: isMe ? Colors.white : Theme.of(context).colorScheme.onSurface, fontSize: 13, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      message.fileSize ?? '',
                      style: GoogleFonts.poppins(color: isMe ? Colors.white70 : Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DateFormat('h:mm a').format(message.timestamp),
                style: GoogleFonts.poppins(color: isMe ? Colors.white70 : Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 10),
              ),
              if (isMe) ...[const SizedBox(width: 4), _buildTick(context)],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTextMessage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Sender name — only show on received messages
          if (!isMe && message.senderName.trim().isNotEmpty) ...[
            Text(message.senderName, style: GoogleFonts.poppins(color: Color(senderColor ?? 0xFF96E7F9), fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
          ],
          _buildTextMessageContent(context),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.isEdited && !message.isDeleted) ...[
                Text(
                  '(edited)',
                  style: GoogleFonts.poppins(
                    color: isMe ? Colors.white70 : Theme.of(context).colorScheme.onSurface.withOpacity(0.54),
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Text(
                DateFormat('h:mm a').format(message.timestamp),
                style: GoogleFonts.poppins(color: isMe ? Colors.white70 : Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 10),
              ),
              if (isMe) ...[const SizedBox(width: 4), _buildTick(context)],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageMessage(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(18),
        topRight: const Radius.circular(18),
        bottomLeft: Radius.circular(isMe ? 18 : 4),
        bottomRight: Radius.circular(isMe ? 4 : 18),
      ),
      child: Stack(
        children: [
          CachedNetworkImage(
            imageUrl: message.imageUrl ?? '',
            width: 220,
            height: 200,
            fit: BoxFit.cover,
            placeholder:
                (_, __) => Container(
                  width: 220,
                  height: 200,
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
            errorWidget:
                (_, __, ___) => Container(
                  width: 220,
                  height: 200,
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  child: Icon(Icons.broken_image, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), size: 40),
                ),
          ),
          // Sender name at top-left for groups
          if (isGroup && !isMe && message.senderName.trim().isNotEmpty)
            Positioned(
              top: 8,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
                child: Text(
                  message.senderName,
                  style: GoogleFonts.poppins(color: Color(senderColor ?? 0xFF96E7F9), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          Positioned(
            bottom: 6,
            right: 10,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('h:mm a').format(message.timestamp),
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 10, shadows: [const Shadow(color: Colors.black, blurRadius: 4)]),
                ),
                if (isMe) ...[const SizedBox(width: 4), _buildTick(context, shadow: true)],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Tick status for outgoing messages.
  // With the current backend we can reliably distinguish only between:
  // - sent (persisted to Firestore)
  // - read (other participant has opened the chat, i.e. markAsRead ran)
  // So we render a 2‑state tick: single (sent) → double blue (read).
  Widget _buildTick(BuildContext context, {bool shadow = false}) {
    final List<Shadow>? shadows = shadow ? [const Shadow(color: Colors.black, blurRadius: 3)] : null;

    if (message.isRead) {
      // Read: double blue tick
      return Icon(Icons.done_all, size: 14, color: const Color(0xFF48CAE4), shadows: shadows);
    }

    // Sent (but not yet marked read): single tick
    return Icon(Icons.check, size: 13, color: isMe ? Colors.white70 : Theme.of(context).colorScheme.onSurface.withOpacity(0.38), shadows: shadows);
  }

  Widget _buildTextMessageContent(BuildContext context) {
    if (searchQuery.isEmpty || !message.content.toLowerCase().contains(searchQuery.toLowerCase())) {
      return Text(
        message.content,
        style: GoogleFonts.poppins(color: isMe ? Colors.white : Theme.of(context).colorScheme.onSurface, fontSize: 14, height: 1.4),
      );
    }

    final String content = message.content;
    final List<TextSpan> spans = [];
    final String query = searchQuery.toLowerCase();

    int start = 0;
    int index = content.toLowerCase().indexOf(query);

    while (index >= 0) {
      if (index > start) {
        spans.add(TextSpan(text: content.substring(start, index)));
      }
      spans.add(TextSpan(
        text: content.substring(index, index + query.length),
        style: TextStyle(
          backgroundColor: isCurrentMatch ? Colors.orange : Colors.yellow.withOpacity(0.5),
          color: Colors.black,
          fontWeight: FontWeight.bold,
        ),
      ));
      start = index + query.length;
      index = content.toLowerCase().indexOf(query, start);
    }

    if (start < content.length) {
      spans.add(TextSpan(text: content.substring(start)));
    }

    return RichText(
      text: TextSpan(
        style: GoogleFonts.poppins(color: isMe ? Colors.white : Theme.of(context).colorScheme.onSurface, fontSize: 14, height: 1.4),
        children: spans,
      ),
    );
  }
}
