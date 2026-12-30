import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  String _formatDate(dynamic date) {
    if (date is Timestamp) {
      final value = date.toDate();
      return '${value.day}/${value.month}/${value.year}';
    }
    return 'Just now';
  }

  Future<void> _markAsRead(
      String notificationId,
      BuildContext context,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update notification.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in to view notifications.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Firestore Error:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final notifications = snapshot.data?.docs ?? [];
          debugPrint('Logged-in UID: ${user.uid}');
          debugPrint('Notifications found: ${notifications.length}');
          debugPrint('Firebase Project: ${Firebase.app().options.projectId}');
          debugPrint('Logged-in UID: ${user.uid}');
          debugPrint('Notifications found: ${notifications.length}');
          if (notifications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.primary
                            .withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 65,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      "You're all caught up!",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Updates about your account and items "
                          "will appear here.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context)
                            .textTheme.bodyMedium?.color
                            ?.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final sortedNotifications = [...notifications];

          sortedNotifications.sort((a, b) {
            final dateA = a.data()['createdAt'];
            final dateB = b.data()['createdAt'];

            final timeA = dateA is Timestamp
                ? dateA.millisecondsSinceEpoch
                : 0;

            final timeB = dateB is Timestamp
                ? dateB.millisecondsSinceEpoch
                : 0;

            return timeB.compareTo(timeA);
          });

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: sortedNotifications.length,
            separatorBuilder: (_, __) =>
            const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final document = sortedNotifications[index];
              final notification = document.data();

              final isRead = notification['isRead'] == true;
              final type = notification['type'] ?? 'account';

              final title =
                  notification['title'] ?? 'Notification';

              final message =
                  notification['message'] ?? '';

              final icon = type == 'account'
                  ? Icons.account_circle_outlined
                  : Icons.inventory_2_outlined;

              return Card(
                elevation: isRead ? 0 : 2,
                color: isRead
                    ? Theme.of(context).cardColor
                    : AppColors.primary.withValues(alpha: 0.06),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    backgroundColor:
                    AppColors.primary.withValues(alpha: 0.12),
                    child: Icon(
                      icon,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    title.toString(),
                    style: TextStyle(
                      fontWeight: isRead
                          ? FontWeight.w500
                          : FontWeight.bold,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(message.toString()),
                        const SizedBox(height: 7),
                        Text(
                          _formatDate(notification['createdAt']),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: isRead
                      ? const Icon(
                    Icons.check_circle_outline,
                    color: Colors.grey,
                  )
                      : IconButton(
                    tooltip: 'Mark as read',
                    icon: const Icon(
                      Icons.mark_email_read_outlined,
                    ),
                    color: AppColors.primary,
                    onPressed: () => _markAsRead(
                      document.id,
                      context,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
