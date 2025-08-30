import 'package:flutter/material.dart';
import 'package:task_manger/data/services/user_service.dart';
import 'package:task_manger/ui/screens/profile_screen.dart';
import 'package:task_manger/ui/screens/sign_in_screen.dart';
import 'package:task_manger/ui/utils/app_colors.dart';

class TMAppBar extends StatefulWidget implements PreferredSizeWidget {
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  
  const TMAppBar({
    super.key,
    this.isProfileScreenOpen = false,
  });
  
  final bool isProfileScreenOpen;
  
  @override
  State<TMAppBar> createState() => _TMAppBarState();
}

class _TMAppBarState extends State<TMAppBar> {
  final UserService _userService = UserService();
  bool _isLoading = true;
  String _userName = '';
  String _userEmail = '';
  String? _photoUrl; // Store the user's profile photo URL
  
  @override
  void initState() {
    super.initState();
    _loadUserData();
  }
  
  Future<void> _loadUserData() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });
    
    final response = await _userService.getUserData();
    
    if (!mounted) return;
    
    setState(() {
      _isLoading = false;
      
      if (response.isSuccess && response.responseData != null) {
        final userData = response.responseData as Map<String, dynamic>;
        _userName = '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'.trim();
        _userEmail = userData['email'] ?? '';
        _photoUrl = userData['photoUrl']; // Get the profile photo URL
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (!widget.isProfileScreenOpen) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ProfileScreen()),
          ).then((_) => _loadUserData()); // Reload data when returning from profile
        }
      },
      child: AppBar(
        backgroundColor: AppColor.themeColor,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18, // Slightly larger to show the image better
              backgroundColor: Colors.white,
              child: _isLoading 
                  ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue))
                  : _buildProfileAvatar(), // Use the new method to display profile image
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isLoading ? 'Loading...' : (_userName.isNotEmpty ? _userName : 'User'),
                    style: const TextStyle(fontSize: 16, color: Colors.white),
                  ),
                  Text(
                    _isLoading ? '' : (_userEmail.isNotEmpty ? _userEmail : 'No email'),
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
            if (!widget.isProfileScreenOpen) // Only show logout if not on profile screen
              IconButton(
                onPressed: () async {
                  final response = await _userService.signOut();
                  if (mounted && response.isSuccess) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const SignInScreen()),
                      (predicate) => false,
                    );
                  }
                },
                icon: const Icon(Icons.logout),
                tooltip: 'Sign Out',
              ),
          ],
        ),
      ),
    );
  }
  
  // Build the avatar with profile image if available, or fallback to initials
  Widget _buildProfileAvatar() {
    // If we have a valid photo URL, use it for the avatar
    if (_photoUrl != null && _photoUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          _photoUrl!,
          width: 36,  // Match the size of the CircleAvatar
          height: 36,
          fit: BoxFit.cover,
          // Show the first letter of the name if image fails to load
          errorBuilder: (context, error, stackTrace) {
            return Center(
              child: Text(
                _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U',
                style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
              ),
            );
          },
          // Show loading indicator while image loads
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) {
              return child; // Image fully loaded, show it
            }
            
            // Still loading, show progress indicator
            return Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  value: loadingProgress.expectedTotalBytes != null 
                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                      : null,
                  color: Colors.blue,
                ),
              ),
            );
          },
        ),
      );
    }
    
    // No photo URL, show first letter of name
    return Text(
      _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U', 
      style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
    );
  }
}
