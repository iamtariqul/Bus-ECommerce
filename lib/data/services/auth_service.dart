import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';
import 'package:task_manger/data/models/network_response.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Check if user is logged in
  bool get isLoggedIn => _auth.currentUser != null;

  // Sign up with email and password
  Future<NetworkResponse> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String mobile,
  }) async {
    try {
      // Create user with email and password
      final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // If user creation is successful, store additional user data in Firestore
      if (userCredential.user != null) {
        await _firestore.collection('users').doc(userCredential.user!.uid).set({
          'email': email,
          'firstName': firstName,
          'lastName': lastName,
          'mobile': mobile,
          'createdAt': FieldValue.serverTimestamp(),
        });

        return NetworkResponse(
          isSuccess: true,
          statusCode: 200,
          responseData: userCredential.user,
        );
      } else {
        return NetworkResponse(
          isSuccess: false,
          statusCode: 400,
          errorMessage: 'Failed to create user',
        );
      }
    } on FirebaseAuthException catch (e) {
      return _handleFirebaseAuthException(e);
    } catch (e) {
      return NetworkResponse(
        isSuccess: false,
        statusCode: 500,
        errorMessage: e.toString(),
      );
    }
  }

  // Sign in with email and password
  Future<NetworkResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      // Log the sign-in attempt (email only, not password for security)
      debugPrint('Attempting to sign in user: $email');
      
      // Attempt to sign in with Firebase Auth
      final UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // If successful, fetch the user's data from Firestore
      if (userCredential.user != null) {
        debugPrint('Sign in successful for user: ${userCredential.user!.uid}');
        
        try {
          // Get user data from Firestore (optional, for additional user info)
          final userDoc = await _firestore.collection('users').doc(userCredential.user!.uid).get();
          
          if (userDoc.exists) {
            debugPrint('User data found in Firestore');
            // You can include user data in the response if needed
            return NetworkResponse(
              isSuccess: true,
              statusCode: 200,
              responseData: {
                'user': userCredential.user,
                'userData': userDoc.data(),
              },
            );
          }
        } catch (firestoreError) {
          // If Firestore fetch fails, still return success with just the auth user
          debugPrint('Error fetching user data from Firestore: $firestoreError');
        }
        
        // Return success with just the auth user if Firestore data isn't available
        return NetworkResponse(
          isSuccess: true,
          statusCode: 200,
          responseData: userCredential.user,
        );
      } else {
        // This shouldn't happen normally, but handle it just in case
        debugPrint('Sign in returned null user despite no exceptions');
        return NetworkResponse(
          isSuccess: false,
          statusCode: 400,
          errorMessage: 'Failed to sign in. Please try again.',
        );
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException during sign in: ${e.code} - ${e.message}');
      return _handleFirebaseAuthException(e);
    } catch (e) {
      debugPrint('Unexpected error during sign in: $e');
      return NetworkResponse(
        isSuccess: false,
        statusCode: 500,
        errorMessage: 'An unexpected error occurred. Please try again.',
      );
    }
  }

  // Sign out
  Future<NetworkResponse> signOut() async {
    try {
      await _auth.signOut();
      return NetworkResponse(
        isSuccess: true,
        statusCode: 200,
      );
    } catch (e) {
      return NetworkResponse(
        isSuccess: false,
        statusCode: 500,
        errorMessage: e.toString(),
      );
    }
  }

  // Reset password
  Future<NetworkResponse> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return NetworkResponse(
        isSuccess: true,
        statusCode: 200,
      );
    } on FirebaseAuthException catch (e) {
      return _handleFirebaseAuthException(e);
    } catch (e) {
      return NetworkResponse(
        isSuccess: false,
        statusCode: 500,
        errorMessage: e.toString(),
      );
    }
  }

  // Handle Firebase Auth Exceptions
  NetworkResponse _handleFirebaseAuthException(FirebaseAuthException e) {
    String errorMessage;
    
    switch (e.code) {
      case 'user-not-found':
        errorMessage = 'No user found with this email.';
        break;
      case 'wrong-password':
        errorMessage = 'Wrong password provided.';
        break;
      case 'email-already-in-use':
        errorMessage = 'The email address is already in use.';
        break;
      case 'weak-password':
        errorMessage = 'The password is too weak.';
        break;
      case 'invalid-email':
        errorMessage = 'The email address is invalid.';
        break;
      default:
        errorMessage = e.message ?? 'An error occurred during authentication.';
    }

    return NetworkResponse(
      isSuccess: false,
      statusCode: 400,
      errorMessage: errorMessage,
    );
  }

  // Show toast message
  void showToast(String message) {
    showToastWidget(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        margin: const EdgeInsets.symmetric(horizontal: 16.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.0),
          color: Colors.black87,
        ),
        child: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      context: null,
      duration: const Duration(seconds: 2),
      position: StyledToastPosition.bottom,
      animation: StyledToastAnimation.fade,
    );
  }
}
