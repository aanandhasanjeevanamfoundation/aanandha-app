import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static String _ago(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) return '${diff.inDays} day ago';
    return '${time.day}/${time.month}/${time.year}';
  }

  static IconData _icon(NotificationKind kind) => switch (kind) {
    NotificationKind.session => Icons.videocam,
    NotificationKind.event => Icons.event,
    NotificationKind.general => Icons.notifications,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appNotifications,
      builder: (context, _) {
        final items = appNotifications.items;
        return Scaffold(
          appBar: plainAppBar(
            'Notifications',
            actions: [
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'read':
                      appNotifications.markAllRead();
                    case 'clear':
                      appNotifications.clearAll();
                    case 'test':
                      appNotifications.receive(
                        title: 'Test notification',
                        body: 'This is how a new message will look.',
                      );
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'read', child: Text('Mark all as read')),
                  PopupMenuItem(value: 'clear', child: Text('Clear all')),
                  PopupMenuItem(
                    value: 'test',
                    child: Text('Send test notification'),
                  ),
                ],
              ),
            ],
          ),
          body: items.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 56,
                        color: AppColors.muted,
                      ),
                      SizedBox(height: 12),
                      Text('No notifications yet'),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final n = items[i];
                    return Dismissible(
                      key: ValueKey(n.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) => appNotifications.remove(n.id),
                      child: SoftCard(
                        color: n.read
                            ? AppColors.card
                            : const Color(0xFFEAF2E4),
                        onTap: () => appNotifications.markRead(n.id),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconBadge(icon: _icon(n.kind)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    n.title,
                                    style: TextStyle(
                                      fontWeight: n.read
                                          ? FontWeight.w600
                                          : FontWeight.w800,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(n.body),
                                  const SizedBox(height: 6),
                                  Text(
                                    _ago(n.time),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!n.read)
                              Container(
                                width: 10,
                                height: 10,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: const BoxDecoration(
                                  color: Colors.redAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
