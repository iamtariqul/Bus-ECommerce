import 'package:flutter/material.dart';
import 'package:task_manger/data/models/car_service_product.dart';
import 'package:task_manger/data/models/cart_item.dart';

class CartService extends ChangeNotifier {
  // Singleton pattern
  static final CartService _instance = CartService._internal();
  
  factory CartService() {
    return _instance;
  }
  
  CartService._internal();
  
  // Cart items
  final List<CartItem> _items = [];
  
  // Getters
  List<CartItem> get items => _items;
  
  int get itemCount => _items.length;
  
  int get totalQuantity => _items.fold(0, (sum, item) => sum + item.quantity);
  
  double get totalPrice => _items.fold(0.0, (sum, item) => sum + item.totalPrice);
  
  bool get isEmpty => _items.isEmpty;
  
  // Methods
  void addToCart(CarServiceProduct product) {
    final existingIndex = _items.indexWhere((item) => item.product.id == product.id);
    
    if (existingIndex >= 0) {
      // Product already in cart, increase quantity
      _items[existingIndex].quantity += 1;
    } else {
      // Add new product to cart
      _items.add(CartItem(product: product));
    }
    
    notifyListeners();
  }
  
  void removeFromCart(String productId) {
    _items.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }
  
  void decreaseQuantity(String productId) {
    final existingIndex = _items.indexWhere((item) => item.product.id == productId);
    
    if (existingIndex >= 0) {
      if (_items[existingIndex].quantity > 1) {
        // Decrease quantity if more than 1
        _items[existingIndex].quantity -= 1;
      } else {
        // Remove item if quantity would become 0
        _items.removeAt(existingIndex);
      }
      
      notifyListeners();
    }
  }
  
  void increaseQuantity(String productId) {
    final existingIndex = _items.indexWhere((item) => item.product.id == productId);
    
    if (existingIndex >= 0) {
      _items[existingIndex].quantity += 1;
      notifyListeners();
    }
  }
  
  void clearCart() {
    _items.clear();
    notifyListeners();
  }
  
  bool isInCart(String productId) {
    return _items.any((item) => item.product.id == productId);
  }
}
