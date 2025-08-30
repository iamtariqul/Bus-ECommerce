import 'package:flutter/material.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';
import 'package:task_manger/data/services/user_service.dart';
import 'package:task_manger/ui/screens/sign_in_screen.dart';
import 'package:task_manger/ui/widgets/tm_app_bar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserService _userService = UserService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _photoUrlController = TextEditingController();
  
  bool _isLoading = true;
  bool _isSaving = false;
  String? _photoUrl;
  bool _isValidImageUrl = false;
  
  @override
  void initState() {
    super.initState();
    _loadUserData();
  }
  
  @override
  void dispose() {
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }
  
  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });
    
    final response = await _userService.getUserData();
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      
      if (response.isSuccess && response.responseData != null) {
        final userData = response.responseData as Map<String, dynamic>;
        _emailController.text = userData['email'] ?? '';
        _firstNameController.text = userData['firstName'] ?? '';
        _lastNameController.text = userData['lastName'] ?? '';
        _phoneController.text = userData['mobile'] ?? '';
        
        _photoUrl = userData['photoUrl'];
        _photoUrlController.text = _photoUrl ?? '';
        if (_photoUrl != null && _photoUrl!.isNotEmpty) {
          _isValidImageUrl = true;
        }
      } else {
        // Show error message
        showToast('Failed to load user data: ${response.errorMessage}', context: context);
      }
    }
  }
  
  Future<void> _updateProfile() async {
    if (!_validateInputs()) return;
    
    setState(() {
      _isSaving = true;
    });
    
    final response = await _userService.updateUserData(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      mobile: _phoneController.text.trim(),
      photoUrl: _photoUrl,
    );
    
    if (mounted) {
      setState(() {
        _isSaving = false;
      });
      
      if (response.isSuccess) {
        showToast('Profile updated successfully', context: context);
      } else {
        showToast('Failed to update profile: ${response.errorMessage}', context: context);
      }
    }
  }
  
  bool _validateInputs() {
    if (_firstNameController.text.trim().isEmpty) {
      showToast('Please enter your first name', context: context);
      return false;
    }
    if (_lastNameController.text.trim().isEmpty) {
      showToast('Please enter your last name', context: context);
      return false;
    }
    if (_phoneController.text.trim().isEmpty) {
      showToast('Please enter your phone number', context: context);
      return false;
    }
    return true;
  }

  // Validate image URL by attempting to load it
  Future<void> _validateImageUrl(String url) async {
    if (url.isEmpty) {
      setState(() {
        _isValidImageUrl = false;
        _photoUrl = null;
      });
      return;
    }

    // Simple URL validation
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      setState(() {
        _isValidImageUrl = false;
      });
      return;
    }

    // We'll set the URL, and the Image widget's error builder will handle invalid images
    setState(() {
      _isValidImageUrl = true;
      _photoUrl = url;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TMAppBar(
        isProfileScreenOpen: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 48),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Update Profile',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            // Sign out and navigate to sign in screen
                            final response = await _userService.signOut();
                            if (mounted) {
                              if (response.isSuccess) {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(builder: (context) => const SignInScreen()),
                                  (route) => false,
                                );
                              } else {
                                showToast('Failed to sign out: ${response.errorMessage}', context: context);
                              }
                            }
                          },
                          child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildPhotoPicker(),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(hintText: 'Email'),
                      readOnly: true, // Email cannot be changed
                      enabled: false,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(hintText: 'First name'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _lastNameController,
                      decoration: const InputDecoration(hintText: 'Last name'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(hintText: 'Phone'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        hintText: 'Password',
                        helperText: 'Leave blank to keep current password',
                      ),
                    ),
                    const SizedBox(height: 16),
                    _isSaving
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _updateProfile,
                            child: const Text('Update Profile'),
                          ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPhotoPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Profile Photo',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        
        // Image preview
        if (_photoUrl != null && _photoUrl!.isNotEmpty) ...[
          Center(
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade300, width: 2),
              ),
              child: ClipOval(
                child: Image.network(
                  _photoUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey.shade200,
                      child: const Icon(
                        Icons.broken_image,
                        size: 50,
                        color: Colors.grey,
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                (loadingProgress.expectedTotalBytes ?? 1)
                            : null,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        
        // URL Input field
        TextFormField(
          controller: _photoUrlController,
          decoration: InputDecoration(
            hintText: 'Paste image URL here',
            labelText: 'Profile Image URL',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.check_circle),
              color: _isValidImageUrl ? Colors.green : Colors.grey,
              onPressed: () {
                _validateImageUrl(_photoUrlController.text);
              },
            ),
            helperText: 'Enter a direct link to your profile image',
          ),
          onChanged: (value) {
            // Validate after user stops typing for better UX
            Future.delayed(const Duration(milliseconds: 500), () {
              if (_photoUrlController.text == value) {
                _validateImageUrl(value);
              }
            });
          },
        ),
        
        // Validation message
        if (!_isValidImageUrl && _photoUrlController.text.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8.0),
            child: Text(
              'Please enter a valid image URL',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }
}
