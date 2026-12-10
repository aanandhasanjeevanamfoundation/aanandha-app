import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../data/live_schedule.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  /// Only the clock time the notification came: "7:05 PM".
  static String _when(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$hour:${time.minute.toString().padLeft(2, '0')} '
        '${time.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "6 hr 27 min left" until [start].
  static String _left(DateTime start) {
    // Rounded up, so it never says 0 min while the class has not started.
    final minutes = (start.difference(DateTime.now()).inSeconds / 60).ceil();
    if (minutes <= 0) return 'Live now';
    final d = minutes ~/ (24 * 60);
    final h = minutes ~/ 60 % 24;
    final m = minutes % 60;
    if (d > 0) return '$d day $h hr left';
    if (h > 0) return '$h hr $m min left';
    return '$m min left';
  }

  /// The coming classes: only the class time and how long is left.
  Widget _classes() => StreamBuilder<void>(
    stream: Stream<void>.periodic(const Duration(seconds: 15)),
    builder: (context, _) {
      final now = DateTime.now();
      return Column(
        children: [
          for (final (slot, start) in upcomingSlots())
            if (now.isBefore(start.add(Duration(minutes: slot.minutes))))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  child: Row(
                    children: [
                      IconBadge(icon: slot.icon),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            Text(
                              _when(start),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.greenDark,
                              ),
                            ),
                            Text(
                              _left(start),
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      );
    },
  );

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
          body: ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              if (i == 0) return _classes();
              final n = items[i - 1];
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
                  color: n.read ? AppColors.card : const Color(0xFFEAF2E4),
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
                              _when(n.time),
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
