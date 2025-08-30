import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:task_manger/data/models/booking.dart';
import 'package:task_manger/data/models/network_response.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Store user role in memory for quick access
  String? _userRole;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Check if user is logged in
  bool get isLoggedIn => _auth.currentUser != null;

  // Check if current user is admin
  Future<bool> get isAdmin async {
    if (_userRole != null) {
      return _userRole == 'admin';
    }
    
    if (!isLoggedIn) return false;
    
    try {
      final userData = await getUserData();
      if (userData.isSuccess && userData.responseData != null) {
        _userRole = userData.responseData['role'] ?? 'user';
        return _userRole == 'admin';
      }
    } catch (e) {
      debugPrint('Error checking admin status: $e');
    }
    
    return false;
  }
  
  // Sign out the current user
  Future<NetworkResponse> signOut() async {
    try {
      await _auth.signOut();
      _userRole = null; // Clear role on sign out
      return NetworkResponse(
        isSuccess: true,
        statusCode: 200,
      );
    } catch (e) {
      debugPrint('Error signing out: $e');
      return NetworkResponse(
        isSuccess: false,
        statusCode: 500,
        errorMessage: 'Failed to sign out: $e',
      );
    }
  }

  // Get user data from Firestore
  Future<NetworkResponse> getUserData() async {
    try {
      if (currentUserId == null) {
        return NetworkResponse(
          isSuccess: false,
          statusCode: 401,
          errorMessage: 'User not authenticated',
        );
      }

      final DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(currentUserId)
          .get();

      if (!userDoc.exists) {
        return NetworkResponse(
          isSuccess: false,
          statusCode: 404,
          errorMessage: 'User data not found',
        );
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      
      // Store the user role in memory
      _userRole = userData['role'] ?? 'user';
      
      debugPrint('User data fetched successfully: ${userData['firstName']} ${userData['lastName']} (${_userRole})');
      
      return NetworkResponse(
        isSuccess: true,
        statusCode: 200,
        responseData: userData,
      );
    } catch (e) {
      debugPrint('Error fetching user data: $e');
      return NetworkResponse(
        isSuccess: false,
        statusCode: 500,
        errorMessage: 'Failed to fetch user data: $e',
      );
    }
  }

  // Update user data in Firestore
  Future<NetworkResponse> updateUserData({
    String? firstName,
    String? lastName,
    String? mobile,
    String? photoUrl,
  }) async {
    try {
      if (currentUserId == null) {
        return NetworkResponse(
          isSuccess: false,
          statusCode: 401,
          errorMessage: 'User not authenticated',
        );
      }

      // Create a map with only the fields that are provided
      final Map<String, dynamic> updateData = {};
      if (firstName != null) updateData['firstName'] = firstName;
      if (lastName != null) updateData['lastName'] = lastName;
      if (mobile != null) updateData['mobile'] = mobile;
      if (photoUrl != null) updateData['photoUrl'] = photoUrl;
      
      // Add update timestamp
      updateData['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore
          .collection('users')
          .doc(currentUserId)
          .update(updateData);

      return NetworkResponse(
        isSuccess: true,
        statusCode: 200,
        responseData: updateData,
      );
    } catch (e) {
      debugPrint('Error updating user data: $e');
      return NetworkResponse(
        isSuccess: false,
        statusCode: 500,
        errorMessage: 'Failed to update user data: $e',
      );
    }
  }
  
  // Fetch bookings for admin view
  Future<List<Booking>> getBookings({String status = 'all'}) async {
    try {
      if (!(await isAdmin)) {
        throw Exception('Only admins can access bookings');
      }
      
      debugPrint('Fetching bookings with status filter: $status');
      
      // Create query based on status
      Query query;
      
      if (status == 'all') {
        // All bookings: No status filter, just order by creation time
        query = _firestore.collection('bookings')
            .orderBy('createdAt', descending: true);
      } else {
        // Status-specific bookings: First filter by status then order
        query = _firestore.collection('bookings')
            .where('status', isEqualTo: status.toLowerCase()) // Ensure consistent case
            .orderBy('createdAt', descending: true);
      }
      
      // Execute the query
      final snapshot = await query.get();
      
      // Process results
      final bookings = snapshot.docs
          .map((doc) => Booking.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
          
      debugPrint('Found ${bookings.length} bookings with status: $status');
      
      return bookings;
    } catch (e) {
      debugPrint('Error fetching bookings: $e');
      return [];
    }
  }
  
  // Update booking status (for admin)
  Future<bool> updateBookingStatus(String bookingId, String newStatus) async {
    try {
      if (!(await isAdmin)) {
        throw Exception('Only admins can update booking status');
      }
      
      await _firestore.collection('bookings')
          .doc(bookingId)
          .update({
            'status': newStatus.toLowerCase(), // Ensure consistent case
            'updatedAt': FieldValue.serverTimestamp(),
          });
      
      debugPrint('Updated booking $bookingId status to: $newStatus');
      return true;
    } catch (e) {
      debugPrint('Error updating booking status: $e');
      return false;
    }
  }

  // Fetch bookings for the current user
  Future<List<Booking>> getUserBookings() async {
    try {
      final userId = currentUserId;
      
      if (userId == null || userId.isEmpty) {
        debugPrint('Cannot fetch bookings: User not logged in');
        return [];
      }
      
      debugPrint('Fetching bookings for user: $userId');
      
      // Verify that we're using the correct field name and setup proper index
      Query query = _firestore.collection('bookings')
          .where('userId', isEqualTo: userId);
          
      // Add ordering separately to avoid index issues if needed
      try {
        query = query.orderBy('createdAt', descending: true);
      } catch (e) {
        debugPrint('Error adding ordering to query: $e');
        // Continue without ordering if there's an index issue
      }
      
      final snapshot = await query.get();
      
      debugPrint('Firebase query returned ${snapshot.docs.length} documents');
      
      // Explicitly check each document for the userId field
      final validDocs = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final hasUserId = data.containsKey('userId');
        final matchesUser = data['userId'] == userId;
        
        if (!hasUserId) {
          debugPrint('Document ${doc.id} does not have userId field');
        } else if (!matchesUser) {
          debugPrint('Document ${doc.id} has userId ${data['userId']} which does not match current user $userId');
        }
        
        return hasUserId && matchesUser;
      }).toList();
      
      debugPrint('Found ${validDocs.length} valid booking documents with matching userId');
      
      final bookings = validDocs
          .map((doc) => Booking.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
          
      debugPrint('Successfully created ${bookings.length} Booking objects for user $userId');
      
      // If no bookings were found, log document IDs to help debug
      if (bookings.isEmpty && snapshot.docs.isNotEmpty) {
        debugPrint('Warning: Documents found but no valid bookings created. Possible data format issues.');
        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          debugPrint('Doc ID: ${doc.id}, has userId field: ${data.containsKey('userId')}, userId value: ${data['userId']}');
        }
      }
      
      return bookings;
    } catch (e) {
      debugPrint('Error fetching user bookings: $e');
      return [];
    }
  }

  // Helper method to refresh user data and trigger any necessary updates
  Future<void> refreshUserData() async {
    try {
      if (currentUserId == null) {
        debugPrint('Cannot refresh user data: No user logged in');
        return;
      }
      
      debugPrint('Refreshing user data for ${currentUserId}');
      
      // Clear cache or force reload any user data if needed
      
      // Explicitly fetch latest bookings from Firestore to verify they exist
      final snapshot = await _firestore.collection('bookings')
          .where('userId', isEqualTo: currentUserId)
          .orderBy('createdAt', descending: true)
          .get();
      
      debugPrint('Refresh found ${snapshot.docs.length} bookings for user ${currentUserId}');
      
      // If no bookings were found but we just created one, this may indicate a problem
      if (snapshot.docs.isEmpty) {
        debugPrint('Warning: No bookings found during refresh. This may indicate a data synchronization issue.');
      } else {
        // Log the IDs of found bookings for debugging
        final bookingIds = snapshot.docs.map((doc) => doc.id).toList();
        debugPrint('Found booking IDs: $bookingIds');
      }
      
      // For better debugging, directly check if the field exists in at least the first document
      if (snapshot.docs.isNotEmpty) {
        final firstDoc = snapshot.docs.first;
        final data = firstDoc.data();
        debugPrint('First booking userId: ${data['userId']} (should match ${currentUserId})');
        
        // Check for field existence and match
        if (!data.containsKey('userId')) {
          debugPrint('ERROR: userId field missing from booking document');
        } else if (data['userId'] != currentUserId) {
          debugPrint('ERROR: userId mismatch. Document has ${data['userId']} but current user is ${currentUserId}');
        }
      }
    } catch (e) {
      debugPrint('Error refreshing user data: $e');
    }
  }
}
