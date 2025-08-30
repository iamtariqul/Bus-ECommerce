import 'package:flutter/material.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:task_manger/data/models/booking.dart';
import 'package:task_manger/data/models/car_service_product.dart';
import 'package:task_manger/data/services/user_service.dart';
import 'package:task_manger/ui/screens/add_product_screen.dart';
import 'package:task_manger/ui/utils/app_colors.dart';
import 'package:task_manger/ui/widgets/booking_list.dart';
import 'package:task_manger/ui/widgets/service_stats_chart.dart';
import 'package:task_manger/ui/widgets/user_booking_list.dart';
import 'dart:async'; // Import for StreamSubscription

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final UserService _userService = UserService();
  bool _isLoading = true;
  bool _isAdminUser = false;
  bool _isLoadingBookings = false;
  bool _isLoadingUserBookings = false;
  List<CarServiceProduct> _products = [];
  List<CarServiceProduct> _services = [];
  List<Booking> _bookings = [];
  List<Booking> _userBookings = []; // User's bookings
  String _selectedBookingStatus = 'all'; // Default to "all" bookings
  int _selectedProductTab = 0; // 0 = Products, 1 = Services
  
  // For real-time updates
  final List<StreamSubscription> _streamSubscriptions = [];
  
  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
    _loadData();
    
    // Force load user bookings immediately and again after a delay to ensure Firebase auth is initialized
    _loadUserBookings();
    
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        // Reload bookings after a delay to ensure authentication is complete
        _loadUserBookings();
        debugPrint('Reloading user bookings after delay');
      }
    });
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // This will refresh data when dependencies change (like when returning to this screen)
    _refreshBookings();
  }
  
  void _refreshBookings() {
    debugPrint('Refreshing bookings in didChangeDependencies');
    if (mounted) {
      // Force reload all data including user bookings
      _loadUserBookings();
    }
  }
  
  @override
  void dispose() {
    // Cancel all stream subscriptions
    for (var subscription in _streamSubscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
  
  Future<void> _checkAdminStatus() async {
    final isAdmin = await _userService.isAdmin;
    if (mounted) {
      setState(() {
        _isAdminUser = isAdmin;
      });
      
      if (isAdmin) {
        _loadBookings();
        
        // Set up real-time listeners for products and services
        _setupRealtimeListeners();
      }
    }
  }
  
  // Set up real-time Firestore listeners 
  void _setupRealtimeListeners() {
    debugPrint('Setting up real-time listeners for products and services');
    
    // Cancel any existing subscriptions first
    for (var subscription in _streamSubscriptions) {
      subscription.cancel();
    }
    _streamSubscriptions.clear();
    
    // Listen for product changes
    final productStream = FirebaseFirestore.instance
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots();
        
    // Listen for service changes
    final serviceStream = FirebaseFirestore.instance
        .collection('services')
        .orderBy('createdAt', descending: true)
        .snapshots();
        
    // Add listeners and update UI when changes occur
    _streamSubscriptions.add(
      productStream.listen((snapshot) {
        if (mounted) {
          final products = snapshot.docs
              .map((doc) => CarServiceProduct.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
              .toList();
              
          setState(() {
            _products = products;
          });
          debugPrint('Real-time update: ${products.length} products');
        }
      })
    );
    
    _streamSubscriptions.add(
      serviceStream.listen((snapshot) {
        if (mounted) {
          final services = snapshot.docs
              .map((doc) => CarServiceProduct.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
              .toList();
              
          setState(() {
            _services = services;
          });
          debugPrint('Real-time update: ${services.length} services');
        }
      })
    );
  }
  
  Future<void> _loadData() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Load products from Firebase
      final productsSnapshot = await FirebaseFirestore.instance
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();
      
      // Load services from Firebase
      final servicesSnapshot = await FirebaseFirestore.instance
          .collection('services')
          .orderBy('createdAt', descending: true)
          .get();
      
      if (!mounted) return;
      
      final products = productsSnapshot.docs
          .map((doc) => CarServiceProduct.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
          
      final services = servicesSnapshot.docs
          .map((doc) => CarServiceProduct.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
      
      setState(() {
        _products = products;
        _services = services;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _products = [];
        _services = [];
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  Future<void> _loadUserBookings() async {
    debugPrint('Loading user bookings. User ID: ${_userService.currentUserId}');
    
    setState(() {
      _isLoadingUserBookings = true;
    });
    
    try {
      // Check if user is logged in first
      if (!_userService.isLoggedIn) {
        debugPrint('User not logged in. Cannot load bookings.');
        setState(() {
          _userBookings = [];
          _isLoadingUserBookings = false;
        });
        return;
      }
      
      if (!mounted) return;
      
      final bookings = await _userService.getUserBookings();
      
      if (!mounted) return;
      
      setState(() {
        _userBookings = bookings;
        _isLoadingUserBookings = false;
      });
      
      debugPrint('Loaded ${_userBookings.length} user bookings successfully');
      
      // If no bookings were found but user is logged in, this may help debug
      if (_userBookings.isEmpty) {
        debugPrint('No bookings found for user ${_userService.currentUserId}');
      }
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _userBookings = [];
        _isLoadingUserBookings = false;
      });
      
      debugPrint('Error loading user bookings: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading your bookings: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  Future<void> _loadBookings() async {
    if (!_isAdminUser || !mounted) return;
    
    setState(() {
      _isLoadingBookings = true;
    });
    
    try {
      debugPrint('Loading bookings with status filter: $_selectedBookingStatus');
      
      // Clear existing bookings first
      if (mounted) {
        setState(() {
          _bookings = [];
        });
      }
      
      final bookings = await _userService.getBookings(status: _selectedBookingStatus);
      
      if (!mounted) return;
      
      setState(() {
        _bookings = bookings;
        _isLoadingBookings = false;
      });
      
      debugPrint('Updated bookings list: ${_bookings.length} bookings loaded with status $_selectedBookingStatus');
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _bookings = [];
        _isLoadingBookings = false;
      });
      
      debugPrint('Error loading bookings: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading bookings: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _changeBookingStatusFilter(String status) {
    debugPrint('Changing status filter to: $status');
    setState(() {
      _selectedBookingStatus = status.toLowerCase(); // Ensure lowercase for consistency
      _isLoadingBookings = true; // Show loading indicator immediately
    });
    
    // Load the filtered bookings
    _loadBookings().then((_) {
      if (mounted) {
        setState(() {
          // Loading indicator will be hidden by _loadBookings when it completes
          debugPrint('Status filter changed to: $_selectedBookingStatus, loaded ${_bookings.length} bookings');
        });
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () {
            Navigator.pushNamed(context, '/debug/admin');
          },
          child: const Text('Car Doctor'),
        ),
        backgroundColor: AppColor.themeColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              debugPrint('Manual refresh triggered');
              _loadUserBookings();
              if (_isAdminUser) {
                _loadBookings();
              }
            },
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await _loadData();
                await _loadUserBookings();
                if (_isAdminUser) {
                  await _loadBookings();
                }
              },
              child: buildContent(),
            ),
      floatingActionButton: buildFloatingActionButton(),
    );
  }
  
  Widget buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Always show the user bookings section at the top, even if not yet logged in
          buildUserBookingsSection(),
          const Divider(height: 32),
          
          if (_isAdminUser) ...[
            // Admin product management section
            buildAdminProductManagementSection(),
            const Divider(height: 32),
            
            // Admin bookings management
            buildAdminBookingsSection(),
            const Divider(height: 32),
          ],
          
          ServiceStatsChart(
            products: _products,
            services: _services,
          ),
          const SizedBox(height: 16),
          _buildCategoryStats(),
        ],
      ),
    );
  }
  
  Widget buildUserBookingsSection() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue[50]!,
            Colors.white,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Card(
        elevation: 4,
        margin: const EdgeInsets.all(2), // Small margin within the container
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.calendar_month,
                            color: Color(0xFF303F9F),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Your Service Bookings',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF303F9F), // Indigo shade
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () => _forceRefreshBookings(context),
                    tooltip: 'Refresh Bookings',
                    color: AppColor.themeColor,
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),
              
              // If user is not logged in, show login prompt
              if (!_userService.isLoggedIn)
                Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.account_circle,
                        size: 48,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Please log in to view your service bookings',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pushNamed('/login');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.themeColor,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Log In'),
                      ),
                    ],
                  ),
                )
              else if (_isLoadingUserBookings)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_userBookings.isEmpty)
                Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: Colors.grey,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No service bookings found',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Book a service to see your appointments here',
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          // Navigate to services tab in the main navigation
                          Navigator.of(context).pushReplacementNamed('/services');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.themeColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        icon: const Icon(Icons.directions_car_filled),
                        label: const Text('Browse Services'),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'You have ${_userBookings.length} active booking${_userBookings.length > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            // Navigate to services screen with active bookings tab
                            Navigator.of(context).pushReplacementNamed('/services');
                          },
                          icon: const Icon(Icons.add_circle_outline, size: 16),
                          label: const Text('Book More'),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    UserBookingList(
                      key: ValueKey('${_userBookings.length}_${DateTime.now().millisecondsSinceEpoch}'),
                      bookings: _userBookings,
                      onRefresh: _loadUserBookings,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget buildAdminProductManagementSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange[100],
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.deepOrange,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Admin: Manage Products',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange, 
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadData,
                  tooltip: 'Refresh Products',
                  color: AppColor.themeColor,
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            
            // Tab selection for Products vs Services
            _buildProductTabSelection(),
            
            const SizedBox(height: 16),
            
            // Product or service list with edit/delete options
            _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : _buildProductManagementList(),
          ],
        ),
      ),
    );
  }

  Widget _buildProductTabSelection() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _selectedProductTab = 0),
            style: ElevatedButton.styleFrom(
              backgroundColor: _selectedProductTab == 0 
                  ? AppColor.themeColor 
                  : Colors.grey.shade300,
              foregroundColor: _selectedProductTab == 0 
                  ? Colors.white
                  : Colors.black87,
              elevation: _selectedProductTab == 0 ? 2 : 0,
            ),
            icon: const Icon(Icons.shopping_bag),
            label: const Text('Products'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _selectedProductTab = 1),
            style: ElevatedButton.styleFrom(
              backgroundColor: _selectedProductTab == 1
                  ? AppColor.themeColor
                  : Colors.grey.shade300,
              foregroundColor: _selectedProductTab == 1
                  ? Colors.white
                  : Colors.black87,
              elevation: _selectedProductTab == 1 ? 2 : 0,
            ),
            icon: const Icon(Icons.build),
            label: const Text('Services'),
          ),
        ),
      ],
    );
  }
  
  Widget _buildProductManagementList() {
    // Select products or services based on tab
    final items = _selectedProductTab == 0 ? _products : _services;
    
    if (items.isEmpty) {
      return Center(
        child: Column(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              color: Colors.grey,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'No ${_selectedProductTab == 0 ? 'products' : 'services'} found',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _onTapAddFAB(_selectedProductTab == 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.themeColor,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add),
              label: Text('Add ${_selectedProductTab == 0 ? 'Product' : 'Service'}'),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item.imageUrl.isNotEmpty 
                ? Image.network(
                    item.imageUrl,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 60,
                      height: 60,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image_not_supported),
                    ),
                  )
                : Container(
                    width: 60,
                    height: 60,
                    color: Colors.grey[200],
                    child: const Icon(Icons.image_not_supported),
                  ),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('৳${item.price.toStringAsFixed(2)}'),
                Text(
                  'Category: ${item.category}',
                  style: const TextStyle(fontSize: 12),
                ),
                if (_selectedProductTab == 1 && item.durationMinutes != null)
                  Text(
                    'Duration: ${item.formattedDuration}',
                    style: const TextStyle(fontSize: 12),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => _editProduct(item),
                  tooltip: 'Edit',
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _showDeleteConfirmation(item),
                  tooltip: 'Delete',
                ),
              ],
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }
  
  // Edit a product or service
  void _editProduct(CarServiceProduct product) async {
    final bool isService = product.companyName != null || product.durationMinutes != null;
    
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddProductScreen(
          isService: isService,
          editingProduct: product, // Pass the product to edit
        ),
      ),
    );
    
    if (result == true) {
      // Product was updated, refresh data
      _loadData();
      
      // Show success message
      if (mounted) {
        showToast(
          '${isService ? 'Service' : 'Product'} updated successfully',
          context: context,
          backgroundColor: Colors.green,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    }
  }
  
  // Show confirmation dialog before deleting
  void _showDeleteConfirmation(CarServiceProduct product) {
    final bool isService = product.companyName != null || product.durationMinutes != null;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${isService ? 'Service' : 'Product'}'),
        content: Text(
          'Are you sure you want to delete "${product.name}"? This action cannot be undone.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteProduct(product, isService);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
  }
  
  // Delete product or service from Firebase
  Future<void> _deleteProduct(CarServiceProduct product, bool isService) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );
      
      // Delete from Firebase
      await FirebaseFirestore.instance
          .collection(isService ? 'services' : 'products')
          .doc(product.id)
          .delete();
      
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }
      
      // Refresh data
      _loadData();
      
      // Show success message
      if (mounted) {
        showToast(
          '${isService ? 'Service' : 'Product'} deleted successfully',
          context: context,
          backgroundColor: Colors.green,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }
      
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting ${isService ? 'service' : 'product'}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  Widget buildAdminBookingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Admin: All Service Bookings',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildStatusFilterChip('all', 'All'),
              const SizedBox(width: 8),
              _buildStatusFilterChip('pending', 'Pending'),
              const SizedBox(width: 8),
              _buildStatusFilterChip('confirmed', 'Approved'),
              const SizedBox(width: 8),
              _buildStatusFilterChip('completed', 'Completed'),
              const SizedBox(width: 8),
              _buildStatusFilterChip('cancelled', 'Rejected'),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        _isLoadingBookings
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Showing ${_bookings.length} ${_selectedBookingStatus} bookings',
                    style: const TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  BookingList(
                    key: ValueKey(_selectedBookingStatus),
                    bookings: _bookings,
                    onRefresh: () async {
                      await _loadBookings();
                    },
                  ),
                ],
              ),
      ],
    );
  }
  
  Widget? buildFloatingActionButton() {
    if (!_isAdminUser) return null;
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton.extended(
          heroTag: 'addService',
          onPressed: () => _onTapAddFAB(true),
          backgroundColor: AppColor.themeColor,
          label: const Text('Add Service'),
          icon: const Icon(Icons.miscellaneous_services),
        ),
        const SizedBox(height: 16),
        FloatingActionButton.extended(
          heroTag: 'addProduct',
          onPressed: () => _onTapAddFAB(false),
          backgroundColor: AppColor.themeColor,
          label: const Text('Add Product'),
          icon: const Icon(Icons.add_shopping_cart),
        ),
      ],
    );
  }

  Widget _buildStatusFilterChip(String status, String label) {
    final isSelected = _selectedBookingStatus == status;
    
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => _changeBookingStatusFilter(status),
      backgroundColor: Colors.grey[200],
      selectedColor: AppColor.themeColor.withOpacity(0.2),
      checkmarkColor: AppColor.themeColor,
      labelStyle: TextStyle(
        color: isSelected ? AppColor.themeColor : Colors.black,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildCategoryStats() {
    final categories = ['Maintenance', 'Repair', 'Upgrade', 'Parts'];
    final categoryProducts = categories.map((category) =>
        _products.where((p) => p.category.toLowerCase() == category.toLowerCase()).length).toList();
    final totalProducts = _products.isNotEmpty ? _products.length : 1; // Avoid division by zero

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Category Distribution',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...List.generate(
              categories.length,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          categories[index],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${categoryProducts[index]} items',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColor.themeColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: categoryProducts[index] / totalProducts,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.themeColor.withOpacity(0.7 + (index * 0.1)),
                      ),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onTapAddFAB(bool isService) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddProductScreen(isService: isService),
      ),
    );
    
    // Always refresh user bookings when returning from any screen
    if (mounted) {
      _loadUserBookings();
      
      // Also refresh products/services data if appropriate
      if (result == true) {
        _loadData();
      }
    }
  }

  // This method will force refresh user bookings and also display a toast notification
  void _forceRefreshBookings(BuildContext context) {
    // Show a loading indicator
    setState(() {
      _isLoadingUserBookings = true;
    });
    
    // Force reload bookings
    _loadUserBookings().then((_) {
      // Show toast after loading
      if (mounted) {
        showToast(
          'Bookings refreshed${_userBookings.isNotEmpty ? ' (${_userBookings.length} found)' : ''}',
          context: context,
          backgroundColor: AppColor.themeColor,
          textStyle: const TextStyle(color: Colors.white),
          position: StyledToastPosition.top,
          animation: StyledToastAnimation.slideFromTop,
          duration: const Duration(seconds: 2),
        );
      }
    });
  }
}


