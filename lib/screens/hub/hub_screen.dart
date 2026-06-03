import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:connexci_ai/core/theme.dart';
import 'package:connexci_ai/core/services/auth_service.dart';
import 'package:connexci_ai/core/services/database_service.dart';
import 'package:connexci_ai/models/beacon_model.dart';
import 'package:connexci_ai/models/user_model.dart';
import 'package:connexci_ai/widgets/avatar_widget.dart';
import 'package:connexci_ai/screens/floor/floor_screen.dart';
import 'package:connexci_ai/screens/auth/login_screen.dart';

class HubScreen extends StatefulWidget {
  const HubScreen({Key? key}) : super(key: key);

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> {
  final DatabaseService _dbService = DatabaseService();
  UserModel? _currentUserProfile;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserProfile();
  }

  void _fetchCurrentUserProfile() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    if (authService.user != null) {
      final profile = await _dbService.getUserProfile(authService.user!.uid);
      if (mounted) {
        setState(() {
          _currentUserProfile = profile;
        });
      }
    }
  }

  // Drop a Beacon Overlay / Bottom Sheet
  void _showDropBeaconSheet() {
    if (_currentUserProfile == null) return;
    
    final formKey = GlobalKey<FormState>();
    final spotController = TextEditingController();
    final statusController = TextEditingController();
    String selectedTag = _currentUserProfile!.tags.isNotEmpty 
        ? _currentUserProfile!.tags.first 
        : 'Exam Prep';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color: ConnexciAITheme.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Drop a Beacon',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: ConnexciAITheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Broadcast your current location and what you are up to',
                        style: TextStyle(
                          fontSize: 13,
                          color: ConnexciAITheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Location / Spot
                      TextFormField(
                        controller: spotController,
                        style: const TextStyle(color: ConnexciAITheme.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Spot / Floor (e.g., Library 3rd Floor)',
                          labelStyle: const TextStyle(color: ConnexciAITheme.textSecondary),
                          prefixIcon: const Icon(Icons.location_on_outlined, color: ConnexciAITheme.accentTeal),
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.2),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Where are you?' : null,
                      ),
                      const SizedBox(height: 16),

                      // Action / Objective Status
                      TextFormField(
                        controller: statusController,
                        style: const TextStyle(color: ConnexciAITheme.textPrimary),
                        maxLines: 2,
                        maxLength: 100,
                        decoration: InputDecoration(
                          labelText: 'What are you doing? (e.g., studying Java loops)',
                          labelStyle: const TextStyle(color: ConnexciAITheme.textSecondary),
                          prefixIcon: const Icon(Icons.chat_bubble_outline_rounded, color: ConnexciAITheme.accentTeal),
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.2),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'What are you doing?' : null,
                      ),
                      const SizedBox(height: 12),

                      // Badge Tag Selection
                      const Text(
                        'Category Badge',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: ConnexciAITheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: selectedTag,
                        dropdownColor: ConnexciAITheme.surface,
                        style: const TextStyle(color: ConnexciAITheme.textPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.2),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: (_currentUserProfile!.tags.isNotEmpty 
                                ? _currentUserProfile!.tags 
                                : ['Exam Prep', 'Coding Partner', 'Sports/Cricket', 'Bus Commuter', 'Anime/Gaming'])
                            .map((tag) {
                          return DropdownMenuItem<String>(
                            value: tag,
                            child: Text(tag),
                          );
                        }).toList(),
                        onChanged: (val) => setModalState(() => selectedTag = val!),
                      ),
                      const SizedBox(height: 24),

                      // Submit Broadcast Button
                      ElevatedButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          
                          final newBeacon = BeaconModel(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            hostUid: _currentUserProfile!.uid,
                            hostName: _currentUserProfile!.name,
                            hostAvatarIndex: _currentUserProfile!.avatarIndex,
                            location: spotController.text.trim(),
                            status: statusController.text.trim(),
                            tag: selectedTag,
                            active: true,
                            createdAt: DateTime.now(),
                          );

                          await _dbService.createBeacon(newBeacon);
                          if (mounted) Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          backgroundColor: ConnexciAITheme.accentPurple,
                        ),
                        child: const Text(
                          'Signal Campus',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _signOut() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'THE HUB',
          style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: ConnexciAITheme.textSecondary),
            onPressed: _signOut,
            tooltip: 'Sign Out',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showDropBeaconSheet,
        backgroundColor: ConnexciAITheme.accentPurple,
        icon: const Icon(Icons.radar_rounded, color: Colors.white),
        label: const Text(
          'Drop a Beacon',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Current User Profile Summary Panel (Glassmorphism header)
          if (_currentUserProfile != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(16.0),
                decoration: ConnexciAITheme.glassDecoration(
                  fillColor: Colors.white.withOpacity(0.03),
                ),
                child: Row(
                  children: [
                    AvatarWidget(index: _currentUserProfile!.avatarIndex, size: 54),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentUserProfile!.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: ConnexciAITheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_currentUserProfile!.major} • ${_currentUserProfile!.year}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: ConnexciAITheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Real-time stream of campus beacons
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Active Campus Beacons',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                color: ConnexciAITheme.accentTeal,
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<List<BeaconModel>>(
              stream: _dbService.streamActiveBeacons(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading Beacons: ${snapshot.error}',
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  );
                }
                
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: ConnexciAITheme.accentTeal,
                    ),
                  );
                }

                final beacons = snapshot.data ?? [];
                if (beacons.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.radar_rounded,
                          size: 64,
                          color: Colors.white.withOpacity(0.15),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Quiet floor right now...',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Drop a beacon to signal others!',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.25),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  itemCount: beacons.length,
                  itemBuilder: (context, index) {
                    final beacon = beacons[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14.0),
                      child: _buildBeaconCard(beacon),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // High-fidelity, optimized Beacon Card widget
  Widget _buildBeaconCard(BeaconModel beacon) {
    return Container(
      decoration: ConnexciAITheme.glassDecoration(
        fillColor: Colors.white.withOpacity(0.04),
        borderColor: Colors.white.withOpacity(0.06),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Host Avatar
                AvatarWidget(index: beacon.hostAvatarIndex, size: 40),
                const SizedBox(width: 12),
                
                // Host details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        beacon.hostName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: ConnexciAITheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 12,
                            color: ConnexciAITheme.accentTeal,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              beacon.location,
                              style: const TextStyle(
                                fontSize: 12,
                                color: ConnexciAITheme.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Badge Tag
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: ConnexciAITheme.accentPurple.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: ConnexciAITheme.accentPurple.withOpacity(0.3),
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    beacon.tag,
                    style: const TextStyle(
                      color: ConnexciAITheme.accentPurple,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Beacon Broadcast text
            Text(
              beacon.status,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.35,
                color: ConnexciAITheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            // Step In Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatTimeAgo(beacon.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: ConnexciAITheme.textMuted,
                  ),
                ),
                
                // Join / Chat Button
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FloorScreen(beacon: beacon),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: ConnexciAITheme.primaryGradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.login_rounded, size: 14, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'Step In',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}
