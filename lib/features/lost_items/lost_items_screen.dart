
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/theme/app_colors.dart';

class LostItemsScreen extends StatefulWidget {
  const LostItemsScreen({super.key});

  @override
  State<LostItemsScreen> createState() =>
      _LostItemsScreenState();
}

class _LostItemsScreenState extends State<LostItemsScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Electronics',
    'Books & Notes',
    'Bags',
    'Accessories',
    'Documents',
    'Other',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(dynamic date) {
    if (date is Timestamp) {
      final value = date.toDate();
      return '${value.day}/${value.month}/${value.year}';
    }
    return 'Date unavailable';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lost Items',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Find Your Lost Belongings',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Browse items reported missing on campus.',
              style: TextStyle(color: Colors.grey[600]),
            ),

            const SizedBox(height: 22),

            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search lost items...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, __) =>
                const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  final selected =
                      _selectedCategory == category;

                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.primary,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('items')
                    .where('type', isEqualTo: 'lost')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load lost items.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final documents = snapshot.data?.docs ?? [];

                  final searchText =
                  _searchController.text.trim().toLowerCase();

                  final filteredItems = documents.where((doc) {
                    final data = doc.data();

                    final name =
                    (data['itemName'] ?? '').toString();
                    final description =
                    (data['description'] ?? '').toString();
                    final location =
                    (data['location'] ?? '').toString();
                    final category =
                    (data['category'] ?? '').toString();

                    final matchesSearch =
                        name.toLowerCase().contains(searchText) ||
                            description.toLowerCase().contains(searchText) ||
                            location.toLowerCase().contains(searchText);

                    final matchesCategory =
                        _selectedCategory == 'All' ||
                            category == _selectedCategory;

                    return matchesSearch && matchesCategory;
                  }).toList();

                  if (filteredItems.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 75,
                            color: AppColors.primary.withValues(
                              alpha: 0.6,
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            documents.isEmpty
                                ? 'No Lost Items Yet'
                                : 'No Matching Items',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            documents.isEmpty
                                ? 'Reported lost items will appear here.'
                                : 'Try another search or category.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final doc = filteredItems[index];
                      final item = doc.data();

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          contentPadding:
                          const EdgeInsets.all(14),
                          leading: CircleAvatar(
                            radius: 25,
                            backgroundColor:
                            AppColors.primary.withValues(
                              alpha: 0.12,
                            ),
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          title: Text(
                            (item['itemName'] ?? 'Unnamed Item')
                                .toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (item['category'] ?? 'Other')
                                      .toString(),
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        (item['location'] ??
                                            'Unknown location')
                                            .toString(),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Date: ${_formatDate(item['itemDate'])}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () {
                            _showItemDetails(item);
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showItemDetails(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            (item['itemName'] ?? 'Item Details').toString(),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow(
                  'Category',
                  item['category'],
                ),
                _detailRow(
                  'Description',
                  item['description'],
                ),
                _detailRow(
                  'Location',
                  item['location'],
                ),
                _detailRow(
                  'Date',
                  _formatDate(item['itemDate']),
                ),
                _detailRow(
                  'Status',
                  item['status'],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text((value ?? 'Not provided').toString()),
        ],
      ),
    );
  }
}
