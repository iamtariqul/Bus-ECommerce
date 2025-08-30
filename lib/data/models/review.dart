import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String productId; // Can be product or service ID
  final String userId;
  final String userName;
  final double rating; // 1-5 stars
  final String comment;
  final DateTime createdAt;

  Review({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  // Create from Firebase document
  factory Review.fromFirebase(String id, Map<String, dynamic> data) {
    // Handle different timestamp formats
    DateTime? timestamp;
    final createdAtField = data['createdAt'];
    
    if (createdAtField is Timestamp) {
      timestamp = createdAtField.toDate();
    } else if (createdAtField is DateTime) {
      timestamp = createdAtField;
    }
    
    return Review(
      id: id,
      productId: data['productId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      rating: (data['rating'] ?? 0.0).toDouble(),
      comment: data['comment'] ?? '',
      createdAt: timestamp ?? DateTime.now(),
    );
  }

  // Convert to map for Firebase
  Map<String, dynamic> toFirebase() {
    return {
      'productId': productId,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
} 