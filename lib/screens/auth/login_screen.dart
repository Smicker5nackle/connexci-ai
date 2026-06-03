import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:connexci_ai/core/theme.dart';
import 'package:connexci_ai/core/services/auth_service.dart';
import 'package:connexci_ai/core/services/database_service.dart';
import 'package:connexci_ai/models/user_model.dart';
import 'package:connexci_ai/widgets/avatar_widget.dart';
import 'package:connexci_ai/screens/hub/hub_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _authFormKey = GlobalKey<FormState>();
  final _profileFormKey = GlobalKey<FormState>();
  
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  final _nameController = TextEditingController();
  final _majorController = TextEditingController();
  String _selectedYear = '1st Year';
  
  int _selectedAvatarIndex = 0;
  final List<String> _selectedTags = [];
  
  bool _isSignUp = false;
  bool _isLoading = false;
  bool _showProfileCreation = false;
  String? _newUid; // Store the UID of newly signed up user for onboarding

  final List<String> _yearOptions = ['1st Year', '2nd Year', '3rd Year', '4th Year', 'Postgrad'];
  
  final List<String> _availableTags = [
    'Exam Prep',
    'Coding Partner',
    'Sports/Cricket',
    'Bus Commuter',
    'Anime/Gaming',
    'Hackathon Squad',
    'Late Night Coffee',
    'Gym Buddy'
  ];

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _majorController.dispose();
    super.dispose();
  }

  // Handle Authentication Action
  void _submitAuth() async {
    if (!_authFormKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    final authService = Provider.of<AuthService>(context, listen: false);
    final dbService = DatabaseService();
    
    try {
      if (_isSignUp) {
        // Sign Up
        final creds = await authService.signUpWithEmailAndPassword(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
        
        if (creds.user != null) {
          setState(() {
            _newUid = creds.user!.uid;
            _showProfileCreation = true;
            _isLoading = false;
          });
        }
      } else {
        // Log In
        final creds = await authService.signInWithEmailAndPassword(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
        
        // Fetch profile
        if (creds.user != null) {
          final profile = await dbService.getUserProfile(creds.user!.uid);
          if (profile == null) {
            // Profile doesn't exist, force onboarding
            setState(() {
              _newUid = creds.user!.uid;
              _showProfileCreation = true;
              _isLoading = false;
            });
          } else {
            // Success, navigate to Hub
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HubScreen()),
              );
            }
          }
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll(RegExp(r'\[.*\]'), '').trim()),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // Handle Onboarding Completion
  void _submitProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    if (_newUid == null) return;
    
    setState(() => _isLoading = true);
    final dbService = DatabaseService();
    
    try {
      final newUserProfile = UserModel(
        uid: _newUid!,
        name: _nameController.text.trim(),
        major: _majorController.text.trim(),
        year: _selectedYear,
        avatarIndex: _selectedAvatarIndex,
        tags: _selectedTags,
        createdAt: DateTime.now(),
      );
      
      await dbService.createUserProfile(newUserProfile);
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HubScreen()),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save profile: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient Circles for Premium Depth
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ConnexciAITheme.accentPurple.withOpacity(0.15),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ConnexciAITheme.accentTeal.withOpacity(0.1),
              ),
            ),
          ),
          
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: _showProfileCreation ? _buildProfileStep() : _buildAuthStep(),
                ),
              ),
            ),
          ),
          
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(ConnexciAITheme.accentPurple),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // STAGE 1: Authentication Screen
  Widget _buildAuthStep() {
    return Container(
      key: const ValueKey('AuthStep'),
      padding: const EdgeInsets.all(28.0),
      decoration: ConnexciAITheme.glassDecoration(),
      child: Form(
        key: _authFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // NextFloor Branding Logo Header
            const Center(
              child: Icon(
                Icons.layers_rounded,
                size: 64,
                color: ConnexciAITheme.accentPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Connexci AI',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color: ConnexciAITheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'The Next Floor of Social Interaction',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: ConnexciAITheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),
            
            // Email Input
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: ConnexciAITheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Campus Email',
                labelStyle: const TextStyle(color: ConnexciAITheme.textSecondary),
                prefixIcon: const Icon(Icons.email_outlined, color: ConnexciAITheme.accentPurple),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: ConnexciAITheme.accentPurple, width: 1.5),
                ),
              ),
              validator: (val) => val == null || !val.contains('@') ? 'Enter a valid email' : null,
            ),
            const SizedBox(height: 16),
            
            // Password Input
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              style: const TextStyle(color: ConnexciAITheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Password',
                labelStyle: const TextStyle(color: ConnexciAITheme.textSecondary),
                prefixIcon: const Icon(Icons.lock_outline_rounded, color: ConnexciAITheme.accentPurple),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: ConnexciAITheme.accentPurple, width: 1.5),
                ),
              ),
              validator: (val) => val == null || val.length < 6 ? 'Password must be 6+ characters' : null,
            ),
            const SizedBox(height: 24),
            
            // Submit Button
            ElevatedButton(
              onPressed: _submitAuth,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                backgroundColor: ConnexciAITheme.accentPurple,
                elevation: 4,
              ),
              child: Text(
                _isSignUp ? 'Create Campus Account' : 'Step In',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Toggle Login/Signup
            TextButton(
              onPressed: () => setState(() => _isSignUp = !_isSignUp),
              child: Text(
                _isSignUp ? 'Already on this floor? Login' : 'New to Connexci AI? Register',
                style: const TextStyle(color: ConnexciAITheme.accentTeal),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // STAGE 2: Profile Creation / Onboarding
  Widget _buildProfileStep() {
    return Container(
      key: const ValueKey('ProfileStep'),
      padding: const EdgeInsets.all(24.0),
      decoration: ConnexciAITheme.glassDecoration(),
      child: Form(
        key: _profileFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Claim Your Spot',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: ConnexciAITheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Set up your campus identity card',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: ConnexciAITheme.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            
            // Profile Name
            TextFormField(
              controller: _nameController,
              style: const TextStyle(color: ConnexciAITheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Display Name',
                labelStyle: const TextStyle(color: ConnexciAITheme.textSecondary),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Enter your name' : null,
            ),
            const SizedBox(height: 12),
            
            // Major/Branch
            TextFormField(
              controller: _majorController,
              style: const TextStyle(color: ConnexciAITheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Major / Branch (e.g., Computer Science)',
                labelStyle: const TextStyle(color: ConnexciAITheme.textSecondary),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Enter your branch/major' : null,
            ),
            const SizedBox(height: 12),
            
            // Year of Study Dropdown
            DropdownButtonFormField<String>(
              value: _selectedYear,
              dropdownColor: ConnexciAITheme.surface,
              style: const TextStyle(color: ConnexciAITheme.textPrimary),
              decoration: InputDecoration(
                labelText: 'Year of Study',
                labelStyle: const TextStyle(color: ConnexciAITheme.textSecondary),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: _yearOptions.map((year) {
                return DropdownMenuItem<String>(
                  value: year,
                  child: Text(year),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedYear = val!),
            ),
            const SizedBox(height: 20),
            
            // Avatar Selector Grid (Instant procedurals)
            const Text(
              'Select Minimalist Avatar',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: ConnexciAITheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 64,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: AvatarWidget.avatars.length,
                itemBuilder: (context, index) {
                  final isSelected = _selectedAvatarIndex == index;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedAvatarIndex = index),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10.0),
                      child: AvatarWidget(
                        index: index,
                        size: 52,
                        showBorder: isSelected,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            
            // Tag Badges Selection
            const Text(
              'Survival & Growth Tags (Multiple)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: ConnexciAITheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: _availableTags.map((tag) {
                final isSelected = _selectedTags.contains(tag);
                return FilterChip(
                  label: Text(tag),
                  selected: isSelected,
                  selectedColor: ConnexciAITheme.accentPurple.withOpacity(0.4),
                  checkmarkColor: ConnexciAITheme.accentTeal,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : ConnexciAITheme.textSecondary,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  backgroundColor: Colors.white.withOpacity(0.04),
                  side: BorderSide(
                    color: isSelected ? ConnexciAITheme.accentPurple : Colors.white.withOpacity(0.08),
                  ),
                  onSelected: (_) => _toggleTag(tag),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            
            // Finalize Onboarding Button
            ElevatedButton(
              onPressed: _submitProfile,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                backgroundColor: ConnexciAITheme.accentTeal,
              ),
              child: const Text(
                'Enter The Next Floor',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0A0B10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
