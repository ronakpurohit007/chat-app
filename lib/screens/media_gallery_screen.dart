// lib/screens/media_gallery_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';
import '../providers/theme_provider.dart';
import '../widgets/avatar_widget.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/media_viewer_screens.dart';

class MediaGalleryScreen extends StatefulWidget {
  final String roomId;
  final String chatName;
  final String? photoUrl;

  const MediaGalleryScreen({
    super.key,
    required this.roomId,
    required this.chatName,
    this.photoUrl,
  });

  @override
  State<MediaGalleryScreen> createState() => _MediaGalleryScreenState();
}

class _MediaGalleryScreenState extends State<MediaGalleryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _chatService = ChatService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isLink(String text) {
    final urlRegExp = RegExp(
      r'((https?:\/\/)?(www\.)?[-a-zA-Z0-9@:%._\+~#=]{2,256}\.[a-z]{2,4}\b([-a-zA-Z0-9@:%_\+.~#?&//=]*))',
      caseSensitive: false,
    );
    return urlRegExp.hasMatch(text);
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : ThemeProvider.kGray1,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Theme.of(context).colorScheme.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            AvatarWidget(name: widget.chatName, photoUrl: widget.photoUrl ?? '', size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.chatName, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600)),
                  Text('Media, links, and docs', style: GoogleFonts.poppins(fontSize: 11, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))),
                ],
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF6C63FF),
          labelColor: const Color(0xFF6C63FF),
          unselectedLabelColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
          tabs: const [
            Tab(text: 'Media'),
            Tab(text: 'Docs'),
            Tab(text: 'Links'),
          ],
        ),
      ),
      body: StreamBuilder<List<MessageModel>>(
        stream: _chatService.getMessages(widget.roomId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)));
          }

          final messages = snapshot.data ?? [];
          final media = messages.where((m) => m.type == MessageType.image || m.type == MessageType.video).toList();
          final docs = messages.where((m) => m.type == MessageType.doc).toList();
          final links = messages.where((m) => m.type == MessageType.link || _isLink(m.content)).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildMediaGrid(media),
              _buildDocsList(docs),
              _buildLinksList(links),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMediaGrid(List<MessageModel> media) {
    if (media.isEmpty) return _buildEmptyState('No media shared yet');

    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: media.length,
      itemBuilder: (context, index) {
        final m = media[index];
        final url = m.imageUrl ?? m.fileUrl;
        
        if (url == null) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () {
            if (m.type == MessageType.image) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => FullScreenImageViewer(imageUrl: url, title: m.fileName ?? 'Image')));
            } else if (m.type == MessageType.video) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => FullScreenVideoPlayer(videoUrl: url, title: m.fileName ?? 'Video')));
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: Colors.white12),
                errorWidget: (context, url, error) => const Icon(Icons.error),
              ),
              if (m.type == MessageType.video)
                const Center(child: Icon(Icons.play_circle_fill, color: Colors.white70, size: 32)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDocsList(List<MessageModel> docs) {
    if (docs.isEmpty) return _buildEmptyState('No documents shared yet');

    return ListView.builder(
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final d = docs[index];
        return ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.description, color: Colors.redAccent),
          ),
          title: Text(d.fileName ?? 'Document', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500)),
          subtitle: Text('${d.fileSize ?? ''} • ${DateFormat('dd/MM/yyyy').format(d.timestamp)}', 
            style: GoogleFonts.poppins(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4))),
          trailing: const Icon(Icons.open_in_new, size: 20),
          onTap: () {
            if (d.fileUrl != null) {
              _launchURL(d.fileUrl!);
            }
          },
        );
      },
    );
  }

  Widget _buildLinksList(List<MessageModel> links) {
    if (links.isEmpty) return _buildEmptyState('No links shared yet');

    return ListView.builder(
      itemCount: links.length,
      itemBuilder: (context, index) {
        final l = links[index];
        return ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.link, color: Colors.blueAccent),
          ),
          title: Text(l.content, maxLines: 2, overflow: TextOverflow.ellipsis, 
               style: GoogleFonts.poppins(fontSize: 14, color: Colors.blueAccent, decoration: TextDecoration.underline)),
          subtitle: Text(DateFormat('dd/MM/yyyy').format(l.timestamp), 
            style: GoogleFonts.poppins(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4))),
          onTap: () {
            // Extract URL from content if it's a text message with link
            String url = l.content;
            if (l.type == MessageType.text) {
              final urlRegExp = RegExp(
                r'((https?:\/\/)?(www\.)?[-a-zA-Z0-9@:%._\+~#=]{2,256}\.[a-z]{2,4}\b([-a-zA-Z0-9@:%_\+.~#?&//=]*))',
                caseSensitive: false,
              );
              final match = urlRegExp.firstMatch(l.content);
              if (match != null) {
                url = match.group(0)!;
              }
            }
            
            if (!url.startsWith('http')) {
              url = 'https://$url';
            }
            _launchURL(url);
          },
        );
      },
    );
  }

  Widget _buildEmptyState(String text) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.perm_media_outlined, size: 64, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
          const SizedBox(height: 16),
          Text(text, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3))),
        ],
      ),
    );
  }
}
