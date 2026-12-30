
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _updateStudentStatus(
      String userId,
      String status,
      ) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'status': status,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'active'
                ? 'Student approved successfully!'
                : 'Student registration rejected.',
          ),
          backgroundColor:
          status == 'active' ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action failed: $e')),
      );
    }
  }

  Future<void> _showUserList(
      String title,
      String role, {
        String? status,
      }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('users')
          .where('role', isEqualTo: role);

      if (status != null) {
        query = query.where('status', isEqualTo: status);
      }

      final result = await query.get();

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) {
          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.65,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: result.docs.isEmpty
                      ? const Center(child: Text('No users found.'))
                      : ListView.builder(
                    itemCount: result.docs.length,
                    itemBuilder: (context, index) {
                      final data = result.docs[index].data();

                      return ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          data['name'] ?? 'Unknown User',
                        ),
                        subtitle: Text(
                          'Email: ${data['email'] ?? 'N/A'}\n'
                              'Roll No: ${data['rollNo'] ?? 'N/A'}\n'
                              'Status: ${data['status'] ?? 'N/A'}',
                        ),
                        isThreeLine: true,
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load users: $e'),
        ),
      );
    }
  }

  Widget _buildStatCard(
      String title,
      IconData icon,
      Color color,
      String value,
      VoidCallback onTap,
      ) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminEmail =
        FirebaseAuth.instance.currentUser?.email ?? 'Administrator';

    return Scaffold(
      appBar: AppBar(
        title: const Text('FindIt Admin'),
        backgroundColor: const Color(0xFF172554),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              if (!mounted) return;

              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore
            .collection('users')
            .where('role', isEqualTo: 'student')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading users: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final students = snapshot.data!.docs;

          final pendingStudents = students.where((student) {
            return student.data()['status'] == 'pending';
          }).toList();

          final activeStudents = students.where((student) {
            return student.data()['status'] == 'active';
          }).length;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestore
                .collection('users')
                .where('role', isEqualTo: 'staff')
                .snapshots(),
            builder: (context, staffSnapshot) {
              final totalStaff = staffSnapshot.hasData
                  ? staffSnapshot.data!.docs.length
                  : 0;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, Administrator!',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      adminEmail,
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 25),

                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.1,
                      children: [
                        _buildStatCard(
                          'Total Students',
                          Icons.school,
                          Colors.blue,
                          students.length.toString(),
                              () => _showUserList(
                            'All Students',
                            'student',
                          ),
                        ),
                        _buildStatCard(
                          'Active Students',
                          Icons.verified_user,
                          Colors.green,
                          activeStudents.toString(),
                              () => _showUserList(
                            'Active Students',
                            'student',
                            status: 'active',
                          ),
                        ),
                        _buildStatCard(
                          'Pending Approvals',
                          Icons.pending_actions,
                          Colors.orange,
                          pendingStudents.length.toString(),
                              () => _showUserList(
                            'Pending Approvals',
                            'student',
                            status: 'pending',
                          ),
                        ),
                        _buildStatCard(
                          'Total Staff',
                          Icons.people,
                          Colors.purple,
                          staffSnapshot.hasData
                              ? totalStaff.toString()
                              : '...',
                              () => _showUserList(
                            'All Staff',
                            'staff',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    const Text(
                      'Pending Student Approvals',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 15),

                    if (pendingStudents.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              'No pending student registrations.',
                            ),
                          ),
                        ),
                      ),

                    ...pendingStudents.map((student) {
                      final data = student.data();

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['name'] ?? 'Unknown Student',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Email: ${data['email'] ?? 'N/A'}',
                              ),
                              Text(
                                'Roll No: ${data['rollNo'] ?? 'N/A'}',
                              ),
                              const SizedBox(height: 15),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () =>
                                          _updateStudentStatus(
                                            student.id,
                                            'active',
                                          ),
                                      icon: const Icon(Icons.check),
                                      label: const Text('Approve'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          _updateStudentStatus(
                                            student.id,
                                            'rejected',
                                          ),
                                      icon: const Icon(Icons.close),
                                      label: const Text('Reject'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
