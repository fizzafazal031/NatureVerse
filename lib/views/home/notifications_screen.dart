import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:nature_verse/services/app_localizations.dart';
import 'package:nature_verse/utils/theme_provider.dart';
import 'package:nature_verse/viewmodels/notifications_viewmodel.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationsViewModel _viewModel = NotificationsViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.init();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'disease':
        return Icons.health_and_safety;
      case 'identification':
        return Icons.eco;
      case 'quiz':
        return Icons.emoji_events;
      case 'security':
        return Icons.lock;
      default:
        return Icons.notifications_active;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'disease':
        return Colors.orange;
      case 'identification':
        return const Color(0xFF347A45);
      case 'quiz':
        return Colors.purple;
      case 'security':
        return Colors.blue;
      default:
        return const Color(0xFF347A45);
    }
  }

  String _formatDate(Map<String, dynamic> data) {
    final ts = data['createdAt'];
    DateTime? dt;
    if (ts is Timestamp) {
      dt = ts.toDate().toLocal();
    } else if (data['createdAtIso'] != null) {
      dt = DateTime.tryParse(data['createdAtIso'].toString())?.toLocal();
    }
    if (dt == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final stream = _viewModel.notificationsStream;

    return ValueListenableBuilder<String>(
      valueListenable: AppSettings.language,
      builder: (context, _, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(AppStrings.tr('notifications')),
            backgroundColor: const Color(0xFF347A45),
            foregroundColor: Colors.white,
            actions: _viewModel.hasSignedInUser
                ? [
                    IconButton(
                      tooltip: AppStrings.tr('mark_all_read'),
                      icon: const Icon(Icons.done_all),
                      onPressed: () async {
                        await _viewModel.markAllAsRead();
                      },
                    ),
                    IconButton(
                      tooltip: AppStrings.tr('clear_all'),
                      icon: const Icon(Icons.delete_sweep_outlined),
                      onPressed: () async {
                        await _viewModel.clearAll();
                      },
                    ),
                  ]
                : null,
          ),
          body: !_viewModel.hasSignedInUser || stream == null
              ? _emptyState()
              : Column(
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: AppSettings.notifications,
                      builder: (context, enabled, _) {
                        if (enabled) return const SizedBox.shrink();
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          color: Colors.orange.withValues(alpha: 0.14),
                          child: Row(
                            children: [
                              const Icon(Icons.notifications_off, color: Colors.orange, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  AppStrings.tr('notifications_paused'),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: stream,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return const Center(
                              child: Text('Unable to load notifications right now.'),
                            );
                          }
                          if (snapshot.connectionState == ConnectionState.waiting &&
                              !snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(color: Color(0xFF347A45)),
                            );
                          }

                          final docs = snapshot.data?.docs ?? [];
                          if (docs.isEmpty) {
                            return _emptyState();
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final doc = docs[index];
                              final data = doc.data();
                              final type = (data['type'] ?? 'tip').toString();
                              final isRead = data['isRead'] == true;
                              final color = _colorForType(type);
                              final dateStr = _formatDate(data);

                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: isRead
                                      ? BorderSide.none
                                      : BorderSide(color: color.withValues(alpha: 0.45)),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: color.withValues(alpha: 0.14),
                                    child: Icon(_iconForType(type), color: color),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (data['title'] ?? '').toString(),
                                          style: TextStyle(
                                            fontWeight:
                                                isRead ? FontWeight.w600 : FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      if (!isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF347A45),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text((data['message'] ?? '').toString()),
                                      if (dateStr.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          dateStr,
                                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                                        ),
                                      ],
                                    ],
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.close, size: 18),
                                    onPressed: () {
                                      _viewModel.deleteNotification(doc.id);
                                    },
                                  ),
                                  onTap: () {
                                    if (!isRead) {
                                      _viewModel.markAsRead(doc.id);
                                    }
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
        );
      },
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none,
                size: 85,
                color: Color(0xFF347A45),
              ),
            ),

            const SizedBox(height: 25),

            Text(
              AppStrings.tr('no_notifications'),
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              AppStrings.tr('no_notifications_sub'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
