import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:connexci_ai/core/theme.dart';
import 'package:connexci_ai/core/services/auth_service.dart';
import 'package:connexci_ai/core/services/database_service.dart';
import 'package:connexci_ai/models/beacon_model.dart';
import 'package:connexci_ai/models/message_model.dart';
import 'package:connexci_ai/models/user_model.dart';
import 'package:connexci_ai/widgets/avatar_widget.dart';

class FloorScreen extends StatefulWidget {
  final BeaconModel beacon;

  const FloorScreen({
    Key? key,
    required this.beacon,
  }) : super(key: key);

  @override
  State<FloorScreen> createState() => _FloorScreenState();
}

class _FloorScreenState extends State<FloorScreen> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  UserModel? _currentUserProfile;
  bool _isHost = false;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserProfile();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _fetchCurrentUserProfile() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    if (authService.user != null) {
      final profile = await _dbService.getUserProfile(authService.user!.uid);
      if (mounted) {
        setState(() {
          _currentUserProfile = profile;
          _isHost = widget.beacon.hostUid == authService.user!.uid;
        });
      }
    }
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _currentUserProfile == null) return;

    _messageController.clear();
    
    final newMessage = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderUid: _currentUserProfile!.uid,
      senderName: _currentUserProfile!.name,
      senderAvatarIndex: _currentUserProfile!.avatarIndex,
      text: text,
      timestamp: DateTime.now(),
    );

    try {
      await _dbService.sendMessage(widget.beacon.id, newMessage);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send message: $e')),
        );
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 60,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _deactivateBeacon() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: ConnexciAITheme.surface,
          title: const Text('Deactivate Beacon?'),
          content: const Text('This will close the meetup room and archive the discussion. Are you sure?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: ConnexciAITheme.textSecondary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Close Room', style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _dbService.deactivateBeacon(widget.beacon.id);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Beacon deactivated successfully')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('THE FLOOR'),
        actions: [
          if (_isHost)
            IconButton(
              icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent),
              onPressed: _deactivateBeacon,
              tooltip: 'Deactivate Beacon',
            ),
        ],
      ),
      body: Column(
        children: [
          // Sticky glassmorphic objective header
          _buildObjectiveHeader(),

          // Chat Messages List
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _dbService.streamMessages(widget.beacon.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: ConnexciAITheme.accentPurple));
                }

                final messages = snapshot.data ?? [];
                
                // Trigger auto-scroll on frame complete when new messages arrive
                WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.forum_outlined, size: 48, color: Colors.white.withOpacity(0.1)),
                        const SizedBox(height: 12),
                        Text(
                          'No coordinates exchanged yet.',
                          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Drop a message to align!',
                          style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMyMsg = _currentUserProfile != null && msg.senderUid == _currentUserProfile!.uid;
                    return _buildMessageBubble(msg, isMyMsg);
                  },
                );
              },
            ),
          ),

          // Message Input Field
          _buildMessageInput(),
        ],
      ),
    );
  }

  // Header Details UI
  Widget _buildObjectiveHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: ConnexciAITheme.glassDecoration(
          fillColor: ConnexciAITheme.surface.withOpacity(0.7),
          borderColor: ConnexciAITheme.accentPurple.withOpacity(0.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarWidget(index: widget.beacon.hostAvatarIndex, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            widget.beacon.hostName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: ConnexciAITheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: ConnexciAITheme.accentTeal.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'HOST',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: ConnexciAITheme.accentTeal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 12, color: ConnexciAITheme.accentTeal),
                          const SizedBox(width: 3),
                          Text(
                            widget.beacon.location,
                            style: const TextStyle(fontSize: 11, color: ConnexciAITheme.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.beacon.tag,
                    style: const TextStyle(fontSize: 10, color: ConnexciAITheme.textSecondary),
                  ),
                ),
              ],
            ),
            const Divider(color: Color(0x1EFFFFFF), height: 16),
            Text(
              widget.beacon.status,
              style: const TextStyle(
                fontSize: 13,
                height: 1.3,
                fontWeight: FontWeight.w500,
                color: ConnexciAITheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Individual message bubble representation
  Widget _buildMessageBubble(MessageModel msg, bool isMyMsg) {
    final isHostMsg = msg.senderUid == widget.beacon.hostUid;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: isMyMsg ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMyMsg) ...[
            AvatarWidget(index: msg.senderAvatarIndex, size: 30),
            const SizedBox(width: 8),
          ],
          
          Column(
            crossAxisAlignment: isMyMsg ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isMyMsg)
                Row(
                  children: [
                    Text(
                      msg.senderName,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: ConnexciAITheme.textSecondary),
                    ),
                    if (isHostMsg) ...[
                      const SizedBox(width: 4),
                      Text(
                        '• Host',
                        style: TextStyle(fontSize: 10, color: ConnexciAITheme.accentTeal.withOpacity(0.8), fontWeight: FontWeight.bold),
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: 3),
              Container(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                decoration: BoxDecoration(
                  color: isMyMsg
                      ? ConnexciAITheme.accentPurple.withOpacity(0.85)
                      : Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(12),
                    topRight: const Radius.circular(12),
                    bottomLeft: isMyMsg ? const Radius.circular(12) : Radius.zero,
                    bottomRight: isMyMsg ? Radius.zero : const Radius.circular(12),
                  ),
                ),
                child: Text(
                  msg.text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: ConnexciAITheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _formatTimestamp(msg.timestamp),
                style: const TextStyle(fontSize: 9, color: ConnexciAITheme.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Message entry textfield row
  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 20, top: 8),
      color: Colors.transparent,
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: ConnexciAITheme.glassDecoration(
                borderRadius: 24,
                fillColor: ConnexciAITheme.surface.withOpacity(0.8),
              ),
              child: TextFormField(
                controller: _messageController,
                style: const TextStyle(color: ConnexciAITheme.textPrimary, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Coordinate a spot...',
                  hintStyle: TextStyle(color: ConnexciAITheme.textSecondary, fontSize: 13),
                  contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  border: InputBorder.none,
                ),
                onFieldSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: ConnexciAITheme.accentTeal,
            radius: 20,
            child: IconButton(
              icon: const Icon(Icons.send_rounded, size: 16, color: Color(0xFF0A0B10)),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
