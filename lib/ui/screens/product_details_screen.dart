import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';
import 'package:intl/intl.dart';
import 'package:task_manger/data/models/booking.dart';
import 'package:task_manger/data/models/car_service_product.dart';
import 'package:task_manger/data/models/review.dart';
import 'package:task_manger/data/services/cart_service.dart';
import 'package:task_manger/data/services/user_service.dart';
import 'package:task_manger/ui/utils/app_colors.dart';
import 'package:task_manger/ui/widgets/star_rating.dart';

class ProductDetailsScreen extends StatefulWidget {
  final CarServiceProduct product;
  final bool isService;

  const ProductDetailsScreen({
    super.key,
    required this.product,
    this.isService = false,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  final CartService _cartService = CartService();
  final UserService _userService = UserService();
  final _reviewTextController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  double _userRating = 5.0;
  bool _isSubmittingReview = false;
  bool _isLoadingReviews = true;
  bool _isBookingService = false;
  List<Review> _reviews = [];
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedTime = '10:00 AM';
  final List<String> _availableTimes = [
    '09:00 AM', '10:00 AM', '11:00 AM', '12:00 PM', 
    '01:00 PM', '02:00 PM', '03:00 PM', '04:00 PM', '05:00 PM'
  ];

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  @override
  void dispose() {
    // Ensure keyboard is dismissed when leaving the screen
    FocusManager.instance.primaryFocus?.unfocus();
    _reviewTextController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoadingReviews = true;
    });

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('reviews')
          .where('productId', isEqualTo: widget.product.id)
          .get();  // Remove the orderBy as it requires an index that might not exist

      if (!mounted) return;

      setState(() {
        _reviews = snapshot.docs
            .map((doc) => Review.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
            .toList();
            
        // Sort reviews locally instead
        _reviews.sort((a, b) {
          final aDate = a.createdAt ?? DateTime.now();
          final bDate = b.createdAt ?? DateTime.now();
          return bDate.compareTo(aDate);
        });
        
        _isLoadingReviews = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reviews = [];
        _isLoadingReviews = false;
      });
      
      // Log the error for debugging
      debugPrint('Error loading reviews: $e');
      
      // Show a more user-friendly message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not load reviews. Please try again later.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _submitReview() async {
    try {
      if (_reviewTextController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a comment'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isSubmittingReview = true;
      });

      // For demo purposes, we're using a fixed user ID and name
      // In a real app, you would get this from user authentication
      final userId = 'user_${DateTime.now().millisecondsSinceEpoch}';
      final userName = 'Car Doctor User';

      final reviewData = {
        'productId': widget.product.id,
        'userId': userId,
        'userName': userName,
        'rating': _userRating,
        'comment': _reviewTextController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('reviews')
          .add(reviewData);

      if (!mounted) return;
      
      // Clear the text field
      _reviewTextController.clear();
      
      // Hide keyboard to avoid the key event issue
      FocusScope.of(context).unfocus();
      
      showToast(
        'Review submitted successfully',
        context: context,
        duration: const Duration(seconds: 2),
      );
      
      // Reload reviews after a short delay to ensure the new review is visible
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _loadReviews();
        }
      });
    } catch (e) {
      if (!mounted) return;
      
      // Log the error for debugging
      debugPrint('Error submitting review: $e');
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit review. Please try again later.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingReview = false;
        });
      }
    }
  }

  void _addToCart() {
    _cartService.addToCart(widget.product);
    showToast(
      '${widget.product.name} added to cart',
      context: context,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _bookService() async {
    // Validate inputs
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your phone number'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isBookingService = true;
    });

    try {
      // Get current user ID with validation
      final userId = _userService.currentUserId;
      debugPrint('Creating booking with user ID: $userId');
      
      if (userId == null || userId.isEmpty) {
        throw Exception('You need to be logged in to book a service. Please log in and try again.');
      }
      
      // Create booking object with verified userId
      final booking = Booking.fromService(
        service: widget.product,
        customerName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        appointmentDate: _selectedDate,
        appointmentTime: _selectedTime,
        userId: userId, // Include verified userId
      );

      // Log the booking data for debugging
      debugPrint('Creating booking: ${booking.serviceName} for user: $userId');

      // Save to Firebase with specific document ID based on user and time
      final bookingRef = await FirebaseFirestore.instance
          .collection('bookings')
          .add(booking.toFirebase());
          
      debugPrint('Booking created with ID: ${bookingRef.id}');

      if (!mounted) return;

      // Clear form fields
      _nameController.clear();
      _phoneController.clear();
      
      // Hide keyboard
      FocusScope.of(context).unfocus();

      // Show success message
      showToast(
        'Service booked successfully for ${DateFormat('MMM dd, yyyy').format(_selectedDate)} at $_selectedTime',
        context: context,
        duration: const Duration(seconds: 3),
      );

      // Explicitly force refresh of user bookings
      await _userService.refreshUserData();
      
      // Add small delay to ensure Firebase has time to update
      await Future.delayed(const Duration(milliseconds: 500));

      // Navigate back after successful booking
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pop(context);
        }
      });
    } catch (e) {
      if (!mounted) return;
      
      debugPrint('Error booking service: $e');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not book service: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBookingService = false;
        });
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColor.themeColor,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  double get _averageRating {
    if (_reviews.isEmpty) return 0;
    final total = _reviews.fold(0.0, (sum, review) => sum + review.rating);
    return total / _reviews.length;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Dismiss keyboard when tapping outside text fields
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isService ? 'Service Details' : 'Product Details'),
          backgroundColor: AppColor.themeColor,
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image
              SizedBox(
                width: double.infinity,
                height: 250,
                child: Image.network(
                  widget.product.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[300],
                      child: const Icon(
                        Icons.car_repair,
                        size: 100,
                        color: Colors.grey,
                      ),
                    );
                  },
                ),
              ),
              
              // Product details
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name and category
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.product.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColor.themeColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.product.category,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColor.themeColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Price and rating
                    Row(
                      children: [
                        Text(
                          '৳${widget.product.price.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColor.themeColor,
                          ),
                        ),
                        const Spacer(),
                        if (!_isLoadingReviews) ...[
                          StarRating(rating: _averageRating),
                          const SizedBox(width: 4),
                          Text(
                            '(${_reviews.length})',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Description
                    const Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.product.description,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    
                    if (widget.isService) ...[
                      const SizedBox(height: 16),
                      
                      // Service duration
                      const Text(
                        'Service Duration',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.access_time, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          Text(
                            widget.product.formattedDuration,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      
                      // Service provider
                      if (widget.product.companyName != null && widget.product.companyName!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Service Provider',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.business, color: Colors.grey[700]),
                            const SizedBox(width: 8),
                            Text(
                              widget.product.companyName!,
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                    
                    const SizedBox(height: 24),
                    
                    // Add to cart button or Booking form based on isService
                    if (!widget.isService)
                      ElevatedButton(
                        onPressed: _addToCart,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.themeColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_cart),
                            SizedBox(width: 8),
                            Text('Add to Cart'),
                          ],
                        ),
                      )
                    else
                      _buildServiceBookingForm(),
                    
                    const SizedBox(height: 32),
                    
                    // Reviews section
                    const Text(
                      'Reviews',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Add review form
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Write a Review',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            
                            // Rating selection
                            Row(
                              children: [
                                const Text('Your Rating: '),
                                const SizedBox(width: 8),
                                StarRating(
                                  rating: _userRating,
                                  isEditable: true,
                                  onRatingChanged: (rating) {
                                    setState(() {
                                      _userRating = rating;
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            
                            // Comment field
                            TextField(
                              controller: _reviewTextController,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText: 'Share your experience...',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            
                            // Submit button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isSubmittingReview ? null : _submitReview,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColor.themeColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                child: _isSubmittingReview
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Submit Review'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Reviews list
                    _isLoadingReviews
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : _reviews.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: Text(
                                    'No reviews yet. Be the first to review!',
                                    style: TextStyle(fontSize: 16, color: Colors.grey),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _reviews.length,
                                separatorBuilder: (_, __) => const Divider(),
                                itemBuilder: (context, index) {
                                  final review = _reviews[index];
                                  return ListTile(
                                    title: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              review.userName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              '${review.createdAt.day}/${review.createdAt.month}/${review.createdAt.year}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        StarRating(
                                          rating: review.rating,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(review.comment),
                                    ),
                                    contentPadding: EdgeInsets.zero,
                                  );
                                },
                              ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceBookingForm() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Book This Service',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Name field
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Your Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 12),
            
            // Phone number field
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
            ),
            const SizedBox(height: 16),
            
            // Date picker
            Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.grey),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'Appointment Date:',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _selectDate(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    DateFormat('MMM dd, yyyy').format(_selectedDate),
                    style: TextStyle(
                      color: AppColor.themeColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            
            // Time picker
            Row(
              children: [
                const Icon(Icons.access_time, color: Colors.grey),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'Appointment Time:',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Spacer(),
                DropdownButton<String>(
                  value: _selectedTime,
                  isDense: true,
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedTime = newValue;
                      });
                    }
                  },
                  items: _availableTimes.map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Book button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isBookingService ? null : _bookService,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.themeColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isBookingService
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Book Service'),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 