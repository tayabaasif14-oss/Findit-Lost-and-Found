
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/theme/app_colors.dart';

class ReportItemScreen extends StatefulWidget {
  const ReportItemScreen({super.key});

  @override
  State<ReportItemScreen> createState() =>
      _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  String _itemType = 'Lost';
  String? _selectedCategory;
  DateTime? _selectedDate;

  final TextEditingController _itemNameController =
  TextEditingController();

  final TextEditingController _descriptionController =
  TextEditingController();

  final TextEditingController _locationController =
  TextEditingController();

  bool _isSubmitting = false;

  final List<String> _categories = [
    'Electronics',
    'Books & Notes',
    'Bags',
    'Accessories',
    'Documents',
    'Other',
  ];

  @override
  void dispose() {
    _itemNameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // Select item date
  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (date != null && mounted) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  // Display messages
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Submit report to Firestore
  Future<void> _submitReport() async {
    if (_itemNameController.text.trim().isEmpty) {
      _showMessage('Please enter the item name.');
      return;
    }

    if (_selectedCategory == null) {
      _showMessage('Please select a category.');
      return;
    }

    if (_descriptionController.text.trim().isEmpty) {
      _showMessage('Please enter a description.');
      return;
    }

    if (_locationController.text.trim().isEmpty) {
      _showMessage('Please enter the campus location.');
      return;
    }

    if (_selectedDate == null) {
      _showMessage('Please select the date.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in before submitting a report.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Verify the user's FindIt account
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception('User profile not found.');
      }

      final userData = userDoc.data()!;

      final role = userData['role'];
      final status = userData['status'];

      if (status != 'active' ||
          (role != 'student' && role != 'staff')) {
        throw Exception(
          'Your account is not authorized to submit reports.',
        );
      }

      // Save report
      await FirebaseFirestore.instance.collection('items').add({
        'type': _itemType.toLowerCase(),
        'itemName': _itemNameController.text.trim(),
        'category': _selectedCategory,
        'description': _descriptionController.text.trim(),
        'location': _locationController.text.trim(),
        'itemDate': Timestamp.fromDate(_selectedDate!),
        'reportedBy': user.uid,
        'reporterEmail': user.email,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _showMessage('Your $_itemType item report was submitted!');

      _itemNameController.clear();
      _descriptionController.clear();
      _locationController.clear();

      setState(() {
        _itemType = 'Lost';
        _selectedCategory = null;
        _selectedDate = null;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showMessage('Firebase error: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report an Item'),
      ),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Help reunite belongings with their owners.',
                style: TextStyle(fontSize: 15),
              ),

              const SizedBox(height: 25),

              const Text(
                'What do you want to report?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(child: _typeButton('Lost')),
                  const SizedBox(width: 12),
                  Expanded(child: _typeButton('Found')),
                ],
              ),

              const SizedBox(height: 25),

              _label('Item Name'),

              TextField(
                controller: _itemNameController,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'Enter item name',
                  Icons.inventory_2_outlined,
                ),
              ),

              const SizedBox(height: 20),

              _label('Category'),

              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: _decoration(
                  'Select category',
                  Icons.category_outlined,
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
              ),

              const SizedBox(height: 20),

              _label('Description'),

              TextField(
                controller: _descriptionController,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                decoration: _decoration(
                  'Describe the item...',
                  Icons.description_outlined,
                ),
              ),

              const SizedBox(height: 20),

              _label('Location on Campus'),

              TextField(
                controller: _locationController,
                textInputAction: TextInputAction.done,
                decoration: _decoration(
                  'Where was it lost or found?',
                  Icons.location_on_outlined,
                ),
              ),

              const SizedBox(height: 20),

              _label('Date'),

              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: _decoration(
                    'Select date',
                    Icons.calendar_today_outlined,
                  ),
                  child: Text(
                    _selectedDate == null
                        ? 'Select date'
                        : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                  ),
                ),
              ),

              const SizedBox(height: 20),

              _label('Item Photograph'),

              OutlinedButton.icon(
                onPressed: () {
                  _showMessage(
                    'Photo upload will be added later.',
                  );
                },
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Upload Photograph'),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed:
                  _isSubmitting ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : const Text(
                    'Submit Report',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Lost / Found selection buttons
  Widget _typeButton(String type) {
    final selected = _itemType == type;

    return OutlinedButton(
      onPressed: () {
        setState(() {
          _itemType = type;
        });
      },
      style: OutlinedButton.styleFrom(
        backgroundColor: selected
            ? AppColors.primary
            : Colors.transparent,
        foregroundColor: selected
            ? Colors.white
            : AppColors.primary,
        side: const BorderSide(
          color: AppColors.primary,
        ),
        padding: const EdgeInsets.symmetric(vertical: 15),
      ),
      child: Text(type),
    );
  }

  // Form field labels
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Form field decoration
  InputDecoration _decoration(
      String hint,
      IconData icon,
      ) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
