import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:task_manger/data/models/booking.dart';
import 'package:task_manger/data/services/user_service.dart';
import 'package:task_manger/ui/utils/app_colors.dart';

class BookingList extends StatefulWidget {
  final List<Booking> bookings;
  final Function() onRefresh;

  const BookingList({
    super.key,
    required this.bookings,
    required this.onRefresh,
  });

  @override
  State<BookingList> createState() => _BookingListState();
}

class _BookingListState extends State<BookingList> {
  final UserService _userService = UserService();
  bool _isUpdating = false;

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

  // Update booking status
  Future<void> _updateStatus(String bookingId, String newStatus) async {
    if (_isUpdating) return;
    
    setState(() {
      _isUpdating = true;
    });
    
    try {
      // Ensure status is lowercase for consistency
      final lowerStatus = newStatus.toLowerCase();
      debugPrint('Updating booking $bookingId to status: $lowerStatus');
      
      final success = await _userService.updateBookingStatus(bookingId, lowerStatus);
      
      if (!mounted) return;
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking status updated to $newStatus'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Force refresh the booking list immediately
        await widget.onRefresh();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update booking status'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error during status update: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('Building BookingList with ${widget.bookings.length} bookings');
    
    return widget.bookings.isEmpty
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'No bookings found',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
          )
        : ListView.builder(
            key: UniqueKey(), // Force rebuild when data changes
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.bookings.length,
            itemBuilder: (context, index) {
              final booking = widget.bookings[index];
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Service name and status
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              booking.serviceName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getStatusColor(booking.status).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _getStatusColor(booking.status),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              booking.status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _getStatusColor(booking.status),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      
                      // Price
                      Text(
                        'Price: ৳${booking.servicePrice.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColor.themeColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Customer details
                      const Text(
                        'Customer Details:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: IntrinsicWidth(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.person, size: 16, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(booking.customerName),
                              const SizedBox(width: 16),
                              const Icon(Icons.phone, size: 16, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(booking.phoneNumber),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Appointment details
                      const Text(
                        'Appointment:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: IntrinsicWidth(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(DateFormat('MMM dd, yyyy').format(booking.appointmentDate)),
                              const SizedBox(width: 16),
                              const Icon(Icons.access_time, size: 16, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(booking.appointmentTime),
                            ],
                          ),
                        ),
                      ),
                      
                      // Action buttons for admin - always show in "all" view if not cancelled/completed
                      if (booking.status != 'cancelled' && booking.status != 'completed') ...[
                        const SizedBox(height: 16),
                        Container(
                          alignment: Alignment.centerRight,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: MediaQuery.of(context).size.width - 64, // Subtract padding
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.end,
                                children: [
                                  // Approve/Confirm button - only if pending
                                  if (booking.status == 'pending')
                                    ElevatedButton(
                                      onPressed: _isUpdating
                                          ? null
                                          : () => _updateStatus(booking.id, 'confirmed'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Approve'),
                                    ),
                                  
                                  // Complete button
                                  if (booking.status == 'confirmed' || booking.status == 'pending')
                                    ElevatedButton(
                                      onPressed: _isUpdating
                                          ? null
                                          : () => _updateStatus(booking.id, 'completed'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Complete'),
                                    ),
                                    
                                  // Reject button
                                  ElevatedButton(
                                    onPressed: _isUpdating
                                        ? null
                                        : () => _updateStatus(booking.id, 'cancelled'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Reject'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
  }
} 