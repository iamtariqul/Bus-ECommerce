class CarServiceProduct {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final bool isPopular;
  final String? companyName; // Nullable as it's only for services
  final int? durationMinutes; // Service duration in minutes
  final DateTime? createdAt;

  CarServiceProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    this.isPopular = false,
    this.companyName,
    this.durationMinutes,
    this.createdAt,
  });

  // Helper method to format duration into readable text
  String get formattedDuration {
    if (durationMinutes == null || durationMinutes == 0) {
      return 'N/A';
    }
    
    final hours = durationMinutes! ~/ 60;
    final minutes = durationMinutes! % 60;
    
    if (hours > 0 && minutes > 0) {
      return '$hours hr $minutes min';
    } else if (hours > 0) {
      return '$hours hr';
    } else {
      return '$minutes min';
    }
  }

  // Create from Firebase document
  factory CarServiceProduct.fromFirebase(String id, Map<String, dynamic> data) {
    return CarServiceProduct(
      id: id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      imageUrl: data['imageUrl'] ?? '',
      category: data['category'] ?? 'Other',
      isPopular: data['isPopular'] ?? false,
      companyName: data['companyName'],
      durationMinutes: data['durationMinutes'],
      createdAt: data['createdAt']?.toDate(),
    );
  }

  // Convert to map for Firebase
  Map<String, dynamic> toFirebase() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'category': category,
      'isPopular': isPopular,
      if (companyName != null) 'companyName': companyName,
      if (durationMinutes != null) 'durationMinutes': durationMinutes,
      'createdAt': createdAt ?? DateTime.now(),
    };
  }
}
