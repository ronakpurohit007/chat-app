import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/call_model.dart';
import '../models/user_model.dart';
import '../services/call_service.dart';
import '../services/chat_service.dart';
import '../widgets/avatar_widget.dart';

String _formatDuration(int seconds) {
  if (seconds <= 0) return '';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  if (h > 0) {
    return ' (${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')})';
  }
  return ' (${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')})';
}

class CallListScreen extends StatelessWidget {
  final UserModel currentUser;

  const CallListScreen({Key? key, required this.currentUser}) : super(key: key);

  String _groupKey(CallModel m) {
    final otherId = m.isOutgoing(currentUser.uid) ? m.receiverId : m.callerId;
    // Group only by contact; bottom sheet will separate by date.
    return otherId;
  }

  List<_CallGroup> _buildGroups(List<Map<String, dynamic>> docs) {
    // 1. Convert all docs to models and sort by time, newest first
    final models = docs.map((d) => CallModel.fromMap(d, d['id'] as String)).toList();
    models.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // 2. Group contiguous identical calls
    final List<_CallGroup> groups = [];
    for (final model in models) {
      final key = _groupKey(model);

      if (groups.isNotEmpty && _groupKey(groups.last.latest) == key) {
        // Same contiguous group (same person, same day, same direction, same type)
        groups.last.all.add(model);
      } else {
        // Start a new group
        groups.add(_CallGroup(latest: model, all: [model]));
      }
    }

    return groups;
  }

  void _showDetailSheet(BuildContext context, _CallGroup group, String displayName, String displayPhoto, ChatService chatService) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _CallDetailSheet(
        group: group,
        currentUserId: currentUser.uid,
        displayName: displayName,
        displayPhoto: displayPhoto,
        chatService: chatService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatService = ChatService();

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: CallService().getCallHistory(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final callDocs = snapshot.data ?? [];

        if (callDocs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.call_end, size: 72, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24)),
                const SizedBox(height: 16),
                Text('No call history', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), fontSize: 16)),
              ],
            ),
          );
        }

        final groups = _buildGroups(callDocs);
        final topPadding = MediaQuery.of(context).padding.top + kToolbarHeight;

        return ListView.separated(
          padding: EdgeInsets.only(top: topPadding + 8, bottom: 20),
          itemCount: groups.length,
          separatorBuilder: (_, __) => Divider(color: Theme.of(context).dividerColor.withOpacity(0.05), indent: 70),
          itemBuilder: (context, index) {
            final group = groups[index];
            final model = group.latest;
            final count = group.all.length;

            final isOutgoing = model.isOutgoing(currentUser.uid);
            final isMissed = model.isMissed(currentUser.uid);
            final otherUid = isOutgoing ? model.receiverId : model.callerId;

            final IconData statusIcon;
            final Color statusColor;
            if (isMissed) {
              statusIcon = Icons.call_missed;
              statusColor = Colors.redAccent;
            } else if (isOutgoing) {
              statusIcon = Icons.call_made;
              statusColor = Colors.green;
            } else {
              statusIcon = Icons.call_received;
              statusColor = Colors.green;
            }

            final now = DateTime.now();
            final callDate = model.createdAt;
            final String dateLabel;
            if (_isSameDay(callDate, now)) {
              dateLabel = DateFormat('h:mm a').format(callDate);
            } else if (_isSameDay(callDate, now.subtract(const Duration(days: 1)))) {
              dateLabel = 'Yesterday';
            } else {
              dateLabel = DateFormat('MMM d').format(callDate);
            }

            return StreamBuilder<UserModel?>(
              stream: otherUid.isNotEmpty ? chatService.getUser(otherUid) : Stream.value(null),
              builder: (context, userSnap) {
                final liveUser = userSnap.data;
                final displayName = (liveUser?.name.isNotEmpty == true)
                    ? liveUser!.name
                    : model.getOtherMemberName(currentUser.uid);
                final displayPhoto = (liveUser?.photoUrl.isNotEmpty == true)
                    ? liveUser!.photoUrl
                    : model.getOtherMemberPhoto(currentUser.uid);

                // Determine combined call type label for the whole group
                final hasVideo = group.all.any((c) => c.isVideo);
                final hasVoice = group.all.any((c) => !c.isVideo);
                String typeLabel;
                if (hasVideo && hasVoice) {
                  typeLabel = 'Voice & video';
                } else if (hasVideo) {
                  typeLabel = 'Video';
                } else {
                  typeLabel = 'Voice';
                }

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: AvatarWidget(name: displayName, photoUrl: displayPhoto, size: 52),
                  title: Text(
                    displayName,
                    style: GoogleFonts.poppins(
                      color: isMissed ? Colors.redAccent : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Row(
                    children: [
                      Icon(statusIcon, color: statusColor, size: 15),
                      const SizedBox(width: 3),
                      Text(
                        typeLabel,
                        style: GoogleFonts.poppins(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54),
                          fontSize: 13,
                        ),
                      ),
                      if (count > 1) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: isMissed
                                ? Colors.redAccent.withOpacity(0.2)
                                : Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '($count)',
                            style: GoogleFonts.poppins(
                              color: isMissed
                                  ? Colors.redAccent
                                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.54),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                       Icon(model.isVideo ? Icons.videocam : Icons.call, color: Theme.of(context).colorScheme.primary, size: 20),
                      const SizedBox(height: 2),
                      Text(dateLabel, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38), fontSize: 11)),
                    ],
                  ),
                  onTap: () => _showDetailSheet(context, group, displayName, displayPhoto, chatService),
                );
              },
            );
          },
        );
      },
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ─── Bottom Sheet for Detail View ────────────────────────────────────────────

class _CallDetailSheet extends StatelessWidget {
  final _CallGroup group;
  final String currentUserId;
  final String displayName;
  final String displayPhoto;
  final ChatService chatService;

  const _CallDetailSheet({
    required this.group,
    required this.currentUserId,
    required this.displayName,
    required this.displayPhoto,
    required this.chatService,
  });

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    // Determine combined type for header
    final hasVideo = group.all.any((c) => c.isVideo);
    final hasVoice = group.all.any((c) => !c.isVideo);
    final isVideoOnly = hasVideo && !hasVoice;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle bar
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: Theme.of(context).dividerColor.withOpacity(0.1), borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),

            // Header: avatar + name + call type
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  AvatarWidget(name: displayName, photoUrl: displayPhoto, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18)),
                        Row(
                          children: [
                            Icon(isVideoOnly ? Icons.videocam : Icons.call, color: const Color(0xFF6C63FF), size: 16),
                            const SizedBox(width: 4),
                            Text(
                              hasVideo && hasVoice
                                  ? 'Voice & video calls'
                                  : isVideoOnly
                                      ? 'Video calls'
                                      : 'Voice calls',
                              style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54), fontSize: 13),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6C63FF).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${group.all.length} call${group.all.length == 1 ? '' : 's'}',
                                style: GoogleFonts.poppins(color: const Color(0xFF6C63FF), fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Divider(color: Theme.of(context).dividerColor.withOpacity(0.08)),

            // List of individual calls, grouped by date (Today, Yesterday, etc.)
            Expanded(
              child: ListView.builder(
                controller: controller,
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: group.all.length,
                itemBuilder: (_, i) {
                  final sorted = [...group.all]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
                  final call = sorted[i];
                  final isOutgoing = call.isOutgoing(currentUserId);
                  final isMissed = call.isMissed(currentUserId);

                  final IconData icon;
                  final Color iconColor;
                  final String dirLabel;
                  if (isMissed) {
                    icon = Icons.call_missed;
                    iconColor = Colors.redAccent;
                    dirLabel = 'Missed';
                  } else if (isOutgoing) {
                    icon = Icons.call_made;
                    iconColor = Colors.greenAccent;
                    dirLabel = 'Outgoing';
                  } else {
                    icon = Icons.call_received;
                    iconColor = Colors.greenAccent;
                    dirLabel = 'Incoming';
                  }

                  // Date label per call
                  final now = DateTime.now();
                  final callDate = call.createdAt;
                  String sectionLabel;
                  if (_sameDay(callDate, now)) {
                    sectionLabel = 'Today';
                  } else if (_sameDay(callDate, now.subtract(const Duration(days: 1)))) {
                    sectionLabel = 'Yesterday';
                  } else {
                    sectionLabel = DateFormat('EEE, MMM d, yyyy').format(callDate);
                  }

                  final timeLabel = DateFormat('h:mm a').format(callDate);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (i == 0 ||
                          DateFormat('yyyy-MM-dd').format(sorted[i - 1].createdAt) !=
                              DateFormat('yyyy-MM-dd').format(callDate)) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            sectionLabel,
                            style: GoogleFonts.poppins(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      ListTile(
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: iconColor.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: iconColor, size: 22),
                        ),
                        title: Text(
                          dirLabel,
                          style: GoogleFonts.poppins(
                            color: isMissed ? Colors.redAccent : Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          timeLabel,
                          style: GoogleFonts.poppins(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38),
                            fontSize: 12,
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Icon(
                              call.isVideo ? Icons.videocam_outlined : Icons.call_outlined,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.38),
                              size: 18,
                            ),
                            Text(
                              '${call.status == 'answered' ? 'Answered' : call.status == 'ended' ? 'Ended' : call.status}${_formatDuration(call.duration)}',
                              style: GoogleFonts.poppins(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Group helper ─────────────────────────────────────────────────────────────

class _CallGroup {
  CallModel latest;
  final List<CallModel> all;
  _CallGroup({required this.latest, required this.all});
}
