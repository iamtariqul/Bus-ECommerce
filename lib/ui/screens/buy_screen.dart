import 'package:flutter/material.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:task_manger/data/models/car_service_product.dart';
import 'package:task_manger/data/services/cart_service.dart';
import 'package:task_manger/ui/screens/cart_screen.dart';
import 'package:task_manger/ui/screens/product_details_screen.dart';
import 'package:task_manger/ui/utils/app_colors.dart';
import 'package:task_manger/ui/widgets/product_card.dart';

class BuyScreen extends StatefulWidget {
  const BuyScreen({super.key});

  @override
  State<BuyScreen> createState() => _BuyScreenState();
}

class _BuyScreenState extends State<BuyScreen> {
  List<CarServiceProduct> _products = [];
  String _selectedCategory = 'All';
  final List<String> _categories = ['All', 'Maintenance', 'Repair', 'Upgrade', 'Parts'];
  final CartService _cartService = CartService();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProductsFromFirebase();
  }

  Future<void> _loadProductsFromFirebase() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();

      if (!mounted) return;

      final loadedProducts = snapshot.docs
          .map((doc) => CarServiceProduct.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
          
      setState(() {
        _products = loadedProducts;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _products = [];
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading products: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _filterProductsByCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _loadFilteredProducts(category);
    });
  }

  Future<void> _loadFilteredProducts(String category) async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      QuerySnapshot snapshot;
      
      if (category == 'All') {
        // Load all products with orderBy
        snapshot = await FirebaseFirestore.instance
            .collection('products')
            .orderBy('createdAt', descending: true)
            .get();
      } else {
        // Load products by category without orderBy to avoid composite index requirement
        snapshot = await FirebaseFirestore.instance
            .collection('products')
            .where('category', isEqualTo: category)
            .get();
      }

      if (!mounted) return;

      List<CarServiceProduct> loadedProducts = snapshot.docs
          .map((doc) => CarServiceProduct.fromFirebase(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
      
      // Sort locally by createdAt for filtered categories
      if (category != 'All') {
        loadedProducts.sort((a, b) {
          final aDate = a.createdAt ?? DateTime.now();
          final bDate = b.createdAt ?? DateTime.now();
          return bDate.compareTo(aDate);
        });
      }
          
      setState(() {
        _products = loadedProducts;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error filtering products: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _addToCart(CarServiceProduct product) {
    _cartService.addToCart(product);
    showToast(
      '${product.name} added to cart',
      context: context,
      duration: const Duration(seconds: 2),
    );
  }

  void _navigateToProductDetails(CarServiceProduct product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetailsScreen(
          product: product,
          isService: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Shop Car Products'),
        backgroundColor: AppColor.themeColor,
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartScreen()),
                  );
                },
              ),
              AnimatedBuilder(
                animation: _cartService,
                builder: (context, _) {
                  return _cartService.totalQuantity > 0
                      ? Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '${_cartService.totalQuantity}',
                              style: const TextStyle(color: Colors.white, fontSize: 10),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : const SizedBox.shrink();
                },
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Category filter
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;
                
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        _filterProductsByCategory(category);
                      }
                    },
                    selectedColor: AppColor.themeColor,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Products grid
          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _products.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'No products available',
                          style: TextStyle(fontSize: 18),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadProductsFromFirebase,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.themeColor,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Refresh'),
                        ),
                      ],
                    ),
                  )
                : LayoutBuilder(
              builder: (context, constraints) {
                      return RefreshIndicator(
                        onRefresh: _loadProductsFromFirebase,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.55,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: _products.length,
                    itemBuilder: (context, index) {
                      final product = _products[index];
                      return ProductCard(
                        product: product,
                                onTap: () => _navigateToProductDetails(product),
                      );
                    },
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
