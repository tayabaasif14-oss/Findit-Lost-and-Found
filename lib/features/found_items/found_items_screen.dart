
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/theme/app_colors.dart';

class FoundItemsScreen extends StatefulWidget {
  const FoundItemsScreen({super.key});

  @override
  State<FoundItemsScreen> createState() => _FoundItemsScreenState();
}

class _FoundItemsScreenState extends State<FoundItemsScreen> {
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

  void _showItemDetails(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item['itemName'] ?? 'Found Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Category: ${item['category'] ?? 'Other'}'),
            const SizedBox(height: 8),
            Text('Description: ${item['description'] ?? 'No description'}'),
            const SizedBox(height: 8),
            Text('Location: ${item['location'] ?? 'Unknown'}'),
            const SizedBox(height: 8),
            Text('Date: ${_formatDate(item['itemDate'])}'),
            const SizedBox(height: 8),
            Text('Status: ${item['status'] ?? 'Open'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Found Items',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Items Found on Campus',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Help belongings find their rightful owners.',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 22),

            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search found items...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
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
                  final selected = _selectedCategory == category;

                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    selectedColor: AppColors.success,
                    backgroundColor:
                    AppColors.success.withValues(alpha: 0.10),
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.success,
                    ),
                    side: BorderSide.none,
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
              child: StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('items')
                    .where('type', isEqualTo: 'found')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load found items.'),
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
                    final item = doc.data();

                    final name =
                    (item['itemName'] ?? '').toString().toLowerCase();
                    final description =
                    (item['description'] ?? '').toString().toLowerCase();
                    final location =
                    (item['location'] ?? '').toString().toLowerCase();
                    final category =
                    (item['category'] ?? '').toString();

                    final matchesSearch =
                        name.contains(searchText) ||
                            description.contains(searchText) ||
                            location.contains(searchText);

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
                            Icons.inventory_2_outlined,
                            size: 75,
                            color: AppColors.success.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            documents.isEmpty
                                ? 'No Found Items Yet'
                                : 'No Matching Items',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            documents.isEmpty
                                ? 'Newly reported found items will appear here.'
                                : 'Try another search or category.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[600]),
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
                      final item = filteredItems[index].data();

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: CircleAvatar(
                            backgroundColor:
                            AppColors.success.withValues(alpha: 0.12),
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.success,
                            ),
                          ),
                          title: Text(
                            item['itemName'] ?? 'Unnamed Item',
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
                                  item['category'] ?? 'Other',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Location: ${item['location'] ?? 'Unknown'}',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Date: ${_formatDate(item['itemDate'])}',
                                ),
                              ],
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.success,
                          ),
                          onTap: () => _showItemDetails(item),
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
}
