import 'dart:convert';
import 'package:flutter/material.dart';
import 'data.dart';

/// Live, searchable list of reports. [type] is Lost or Found; [mine] limits to own.
class ReportList extends StatefulWidget {
  final String? type;
  final bool mine;
  const ReportList({super.key, this.type, this.mine = false});
  @override
  State<ReportList> createState() => _ReportListState();
}

class _ReportListState extends State<ReportList> {
  String query = '';
  late final stream = reports.orderBy('createdAt', descending: true).snapshots();

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Search name, category or place', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => query = v.toLowerCase()),
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: stream,
            builder: (context, snap) {
              if (snap.hasError) return const Center(child: Text('Could not load reports.'));
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snap.data!.docs.where((d) {
                final r = d.data();
                return (widget.type == null || r['type'] == widget.type) &&
                    (!widget.mine || r['uid'] == auth.currentUser?.uid) &&
                    '${r['name']} ${r['category']} ${r['location']}'.toLowerCase().contains(query);
              }).toList();
              if (docs.isEmpty) return const Center(child: Text('No items yet.'));
              return ListView(children: [
                for (final d in docs)
                  ExpansionTile(
                    key: ValueKey(d.id),
                    title: Text('${d['type']}: ${d['name']}'),
                    subtitle: Text('${d['category']} • ${d['location']} • ${d['date']}'),
                    childrenPadding: const EdgeInsets.all(16),
                    children: [
                      if (d['photo'] != '') Image.memory(base64Decode(d['photo']), height: 200),
                      Text(d['description']),
                      SelectableText('Contact: ${d['email']}'),
                      if (d['uid'] == auth.currentUser?.uid)
                        TextButton(onPressed: () => d.reference.delete(), child: const Text('Delete (resolved)')),
                    ],
                  ),
              ]);
            },
          ),
        ),
      ]);
}
