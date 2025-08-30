import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:task_manger/data/models/car_service_product.dart';
import 'package:task_manger/ui/utils/app_colors.dart';

class AddProductScreen extends StatefulWidget {
  final bool isService; // true for service, false for product
  final CarServiceProduct? editingProduct; // Existing product to edit, null for new product

  const AddProductScreen({
    super.key, 
    this.isService = false, 
    this.editingProduct,
  });

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _companyController = TextEditingController();
  final _hoursController = TextEditingController(text: '1');
  final _minutesController = TextEditingController(text: '0');
  String _selectedCategory = 'Maintenance';
  bool _isLoading = false;
  bool get _isEditing => widget.editingProduct != null;

  @override
  void initState() {
    super.initState();
    
    // Populate fields if editing an existing product
    if (_isEditing) {
      final product = widget.editingProduct!;
      _nameController.text = product.name;
      _descriptionController.text = product.description;
      _priceController.text = product.price.toString();
      _imageUrlController.text = product.imageUrl;
      _selectedCategory = product.category;
      
      if (widget.isService) {
        _companyController.text = product.companyName ?? '';
        
        // Set duration hours and minutes
        if (product.durationMinutes != null) {
          final hours = product.durationMinutes! ~/ 60;
          final minutes = product.durationMinutes! % 60;
          _hoursController.text = hours.toString();
          _minutesController.text = minutes.toString();
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();
    _companyController.dispose();
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final product = {
        'name': _nameController.text,
        'description': _descriptionController.text,
        'price': double.parse(_priceController.text),
        'imageUrl': _imageUrlController.text,
        'category': _selectedCategory,
        'isPopular': _isEditing ? widget.editingProduct!.isPopular : false,
      };
      
      // Only set createdAt for new products, not when editing
      if (!_isEditing) {
        product['createdAt'] = FieldValue.serverTimestamp();
      } else if (widget.editingProduct!.createdAt != null) {
        // Preserve original creation timestamp when editing
        product['createdAt'] = widget.editingProduct!.createdAt!; // Add ! to force non-nullable
      }

      if (widget.isService) {
        product['companyName'] = _companyController.text;
        // Add duration in minutes (convert hours to minutes and add them)
        int hours = int.tryParse(_hoursController.text) ?? 0;
        int minutes = int.tryParse(_minutesController.text) ?? 0;
        product['durationMinutes'] = hours * 60 + minutes;
      }

      // Add to appropriate collection
      final collection = widget.isService ? 'services' : 'products';
      
      if (_isEditing) {
        // Update existing document
        await FirebaseFirestore.instance
          .collection(collection)
          .doc(widget.editingProduct!.id)
          .update(product);
      } else {
        // Add new document
        await FirebaseFirestore.instance.collection(collection).add(product);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.isService ? "Service" : "Product"} ${_isEditing ? "updated" : "added"} successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_isEditing ? "Edit" : "Add"} ${widget.isService ? "Service" : "Product"}'),
        backgroundColor: AppColor.themeColor,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Display image preview if editing and image URL exists
                    if (_isEditing && _imageUrlController.text.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          _imageUrlController.text,
                          height: 180,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            height: 180,
                            color: Colors.grey[300],
                            child: const Center(
                              child: Icon(Icons.broken_image, size: 64, color: Colors.grey),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Please enter a name' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                      validator: (value) => value?.isEmpty ?? true
                          ? 'Please enter a description'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'Price (৳)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value?.isEmpty ?? true) {
                          return 'Please enter a price';
                        }
                        if (double.tryParse(value!) == null) {
                          return 'Please enter a valid number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _imageUrlController,
                      decoration: const InputDecoration(
                        labelText: 'Image URL',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Please enter an image URL' : null,
                    ),
                    const SizedBox(height: 16),
                    if (widget.isService) ...[
                      TextFormField(
                        controller: _companyController,
                        decoration: const InputDecoration(
                          labelText: 'Company Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => value?.isEmpty ?? true
                            ? 'Please enter a company name'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      // Duration fields
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _hoursController,
                              decoration: const InputDecoration(
                                labelText: 'Hours',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value?.isEmpty ?? true) {
                                  return 'Required';
                                }
                                if (int.tryParse(value!) == null) {
                                  return 'Enter valid number';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _minutesController,
                              decoration: const InputDecoration(
                                labelText: 'Minutes',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value?.isEmpty ?? true) {
                                  return 'Required';
                                }
                                if (int.tryParse(value!) == null) {
                                  return 'Enter valid number';
                                }
                                final minutes = int.parse(value);
                                if (minutes < 0 || minutes > 59) {
                                  return 'Must be 0-59';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Maintenance', 'Repair', 'Upgrade', 'Parts']
                          .map((category) => DropdownMenuItem(
                                value: category,
                                child: Text(category),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedCategory = value);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _saveProduct,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.themeColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        '${_isEditing ? "Update" : "Add"} ${widget.isService ? "Service" : "Product"}',
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
