import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:task_manger/data/models/booking.dart';
import 'package:task_manger/ui/utils/app_colors.dart';

class UserBookingList extends StatelessWidget {
  final List<Booking> bookings;
  final VoidCallback? onRefresh;

  const UserBookingList({
    super.key,
    required this.bookings,
    this.onRefresh,
  });

  // Status color mapping
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
  
  // Get user-friendly status label
  String _getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'PENDING';
      case 'confirmed':
        return 'APPROVED';
      case 'completed':
        return 'COMPLETED';
      case 'cancelled':
        return 'REJECTED';
      default:
        return status.toUpperCase();
    }
  }
  
  // Get status icon
  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.hourglass_top;
      case 'confirmed':
        return Icons.check_circle;
      case 'completed':
        return Icons.verified;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  // Get visual representation for a booking status
  Widget _getStatusIndicator(String status, {double size = 24.0}) {
    Color color;
    IconData icon;
    String tooltip;
    
    switch (status.toLowerCase()) {
      case 'pending':
        color = Colors.orange;
        icon = Icons.hourglass_top;
        tooltip = 'Waiting for approval';
        break;
      case 'confirmed':
        color = Colors.green;
        icon = Icons.check_circle;
        tooltip = 'Approved';
        break;
      case 'completed':
        color = Colors.blue;
        icon = Icons.verified;
        tooltip = 'Completed';
        break;
      case 'cancelled':
        color = Colors.red;
        icon = Icons.cancel;
        tooltip = 'Rejected';
        break;
      default:
        color = Colors.grey;
        icon = Icons.info;
        tooltip = 'Unknown status';
    }
    
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: size,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'You have no bookings yet',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      );
    }
    
    // Build the content
    final content = ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        
        // Calculate date-related information
        final now = DateTime.now();
        final isToday = booking.appointmentDate.year == now.year && 
                       booking.appointmentDate.month == now.month && 
                       booking.appointmentDate.day == now.day;
        final isTomorrow = booking.appointmentDate.year == now.year && 
                          booking.appointmentDate.month == now.month && 
                          booking.appointmentDate.day == now.day + 1;
        
        // Format the date with a special indicator if it's today or tomorrow
        String dateDisplay;
        if (isToday) {
          dateDisplay = "Today";
        } else if (isTomorrow) {
          dateDisplay = "Tomorrow";
        } else {
          dateDisplay = DateFormat('MMM dd, yyyy').format(booking.appointmentDate);
        }
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status header bar
              Container(
                decoration: BoxDecoration(
                  color: _getStatusColor(booking.status),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                child: Row(
                  children: [
                    _getStatusIndicator(booking.status),
                    const SizedBox(width: 8),
                    Text(
                      _getStatusLabel(booking.status),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    // Show countdown for pending/confirmed bookings
                    if (booking.status.toLowerCase() == 'confirmed' || 
                        booking.status.toLowerCase() == 'pending') 
                      _buildCountdown(booking.appointmentDate),
                  ],
                ),
              ),
              
              // Booking details
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Service name with icon
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.car_repair,
                            color: Colors.blue,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                booking.serviceName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Price: ৳${booking.servicePrice.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.themeColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    
                    const Divider(height: 24),
                    
                    // Appointment details with improved visuals
                    Row(
                      children: [
                        _buildInfoItem(
                          Icons.event,
                          'Date',
                          dateDisplay,
                          isHighlighted: isToday || isTomorrow,
                        ),
                        const SizedBox(width: 24),
                        _buildInfoItem(
                          Icons.access_time_filled,
                          'Time',
                          booking.appointmentTime,
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Contact information
                    Row(
                      children: [
                        _buildInfoItem(
                          Icons.person,
                          'Customer',
                          booking.customerName,
                        ),
                        const SizedBox(width: 24),
                        _buildInfoItem(
                          Icons.phone,
                          'Phone',
                          booking.phoneNumber,
                        ),
                      ],
                    ),
                    
                    // Status message
                    const SizedBox(height: 16),
                    _buildStatusMessage(booking.status),
                    
                    // Action buttons based on status
                    const SizedBox(height: 12),
                    _buildActionButtons(booking),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    
    // If a refresh callback is provided, wrap in a RefreshIndicator
    if (onRefresh != null) {
      return RefreshIndicator(
        onRefresh: () async {
          onRefresh!();
        },
        child: ListView(
          shrinkWrap: true,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [content],
        ),
      );
    }
    
    // Otherwise just return the content
    return content;
  }
  
  // Helper to build information items with consistent styling
  Widget _buildInfoItem(IconData icon, String label, String value, {bool isHighlighted = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              color: isHighlighted ? Colors.blue : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
  
  // Build countdown widget for upcoming appointments
  Widget _buildCountdown(DateTime appointmentDate) {
    final now = DateTime.now();
    final difference = appointmentDate.difference(now);
    
    // Don't show countdown if the date is in the past
    if (difference.isNegative) return const SizedBox();
    
    // Format the remaining time
    String remainingTime;
    if (difference.inDays > 0) {
      remainingTime = '${difference.inDays}d remaining';
    } else if (difference.inHours > 0) {
      remainingTime = '${difference.inHours}h remaining';
    } else {
      remainingTime = '${difference.inMinutes}m remaining';
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        remainingTime,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
  
  // Build action buttons based on booking status
  Widget _buildActionButtons(Booking booking) {
    switch (booking.status.toLowerCase()) {
      case 'pending':
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () {
                // TODO: Implement cancel booking functionality
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
              ),
              child: const Text('Cancel Request'),
            ),
          ],
        );
      
      case 'confirmed':
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () {
                // TODO: Implement reschedule functionality
              },
              child: const Text('Reschedule'),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Implement navigation functionality
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.directions, size: 16),
              label: const Text('Get Directions'),
            ),
          ],
        );
        
      case 'completed':
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                // TODO: Implement review functionality
              },
              icon: const Icon(Icons.star, size: 16),
              label: const Text('Leave a Review'),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () {
                // TODO: Implement book again functionality
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.themeColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Book Again'),
            ),
          ],
        );
        
      case 'cancelled':
        return Center(
          child: ElevatedButton(
            onPressed: () {
              // TODO: Implement book again functionality
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.themeColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Book Again'),
          ),
        );
        
      default:
        return const SizedBox();
    }
  }
  
  Widget _buildStatusMessage(String status) {
    String message;
    Color color;
    
    switch (status.toLowerCase()) {
      case 'pending':
        message = 'Your booking is waiting for approval. We\'ll notify you when it\'s approved.';
        color = Colors.orange;
        break;
      case 'confirmed':
        message = 'Great news! Your booking has been approved. Please arrive on time for your appointment.';
        color = Colors.green;
        break;
      case 'completed':
        message = 'This service has been completed. Thank you for choosing Car Doctor!';
        color = Colors.blue;
        break;
      case 'cancelled':
        message = 'This booking was rejected/cancelled. Please contact us for more information.';
        color = Colors.red;
        break;
      default:
        message = 'Booking status: $status';
        color = Colors.grey;
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Information',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: TextStyle(
              fontSize: 13,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
} 