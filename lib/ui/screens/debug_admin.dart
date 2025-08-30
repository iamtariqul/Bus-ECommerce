import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:task_manger/ui/utils/app_colors.dart';

/// This is a debug-only screen for making a user an admin
/// In a real app, this would be done through a proper admin panel
class DebugAdminScreen extends StatefulWidget {
  const DebugAdminScreen({super.key});

  @override
  State<DebugAdminScreen> createState() => _DebugAdminScreenState();
}

class _DebugAdminScreenState extends State<DebugAdminScreen> {
  final _userIdController = TextEditingController();
  bool _isLoading = false;
  String? _resultMessage;
  bool _isSuccess = false;

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  Future<void> _makeAdmin() async {
    final userId = _userIdController.text.trim();
    if (userId.isEmpty) {
      setState(() {
        _resultMessage = 'Please enter a user ID';
        _isSuccess = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _resultMessage = null;
    });

    try {
      // Use current user ID if not specified
      final targetUserId = userId == 'current' 
          ? FirebaseAuth.instance.currentUser?.uid 
          : userId;
          
      if (targetUserId == null) {
        throw Exception('No user ID provided and no user logged in');
      }

      // Check if user exists
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUserId)
          .get();

      if (!userDoc.exists) {
        // Create user document if it doesn't exist
        await FirebaseFirestore.instance
            .collection('users')
            .doc(targetUserId)
            .set({
              'role': 'admin',
              'createdAt': FieldValue.serverTimestamp(),
            });
      } else {
        // Update existing user
        await FirebaseFirestore.instance
            .collection('users')
            .doc(targetUserId)
            .update({
              'role': 'admin',
              'updatedAt': FieldValue.serverTimestamp(),
            });
      }

      setState(() {
        _resultMessage = 'User $targetUserId is now an admin!';
        _isSuccess = true;
      });
    } catch (e) {
      setState(() {
        _resultMessage = 'Error: $e';
        _isSuccess = false;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Make Admin'),
        backgroundColor: AppColor.themeColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'This is a debug-only screen for making a user an admin',
              style: TextStyle(
                fontSize: 16,
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            
            TextField(
              controller: _userIdController,
              decoration: const InputDecoration(
                labelText: 'User ID (or "current" for current user)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            
            ElevatedButton(
              onPressed: _isLoading ? null : _makeAdmin,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.themeColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Make Admin'),
            ),
            
            if (_resultMessage != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isSuccess ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isSuccess ? Colors.green : Colors.red,
                  ),
                ),
                child: Text(
                  _resultMessage!,
                  style: TextStyle(
                    color: _isSuccess ? Colors.green[800] : Colors.red[800],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
} 