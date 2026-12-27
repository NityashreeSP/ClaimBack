import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  bool _checking = false;
  String? _error;
  List<dynamic> _notifications = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.get('/notifications');
      if (!mounted) return;
      final list = res['notifications'] ?? res['data'] ?? [];
      setState(() {
        _notifications = list is List ? list : [];
        _unreadCount = (res['unreadCount'] is int) ? res['unreadCount'] as int : 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _markAsRead(String id) async {
    try {
      await ApiService.put('/notifications/$id/read', {});
      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.apricotAccent,
        ),
      );
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ApiService.put('/notifications/read-all', {});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read'),
          backgroundColor: AppTheme.forestDark,
        ),
      );
      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.apricotAccent,
        ),
      );
    }
  }

  Future<void> _deleteNotification(String id) async {
    try {
      await ApiService.delete('/notifications/$id');
      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.apricotAccent,
        ),
      );
    }
  }

  Future<void> _checkReminders() async {
    setState(() => _checking = true);
    try {
      await ApiService.post('/notifications/check-reminders', {});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reminders checked!'),
          backgroundColor: AppTheme.forestDark,
        ),
      );
      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppTheme.apricotAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.sageBackground,
      appBar: AppBar(
        title: Text(
          _unreadCount > 0 ? 'Notifications ($_unreadCount)' : 'Notifications',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.forestDark, AppTheme.forestSpruce],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: _checking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.bolt_outlined),
            tooltip: 'Check Reminders Now',
            onPressed: _checking ? null : _checkReminders,
          ),
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              style: TextButton.styleFrom(foregroundColor: AppTheme.textLight),
              child: const Text(
                'Mark all read',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.forestSpruce),
                )
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline, color: AppTheme.apricotAccent, size: 40),
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppTheme.textPrimary),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton(onPressed: _loadNotifications, child: const Text('Retry')),
                          ],
                        ),
                      ),
                    )
                  : _notifications.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.notifications_none_outlined,
                                  size: 48,
                                  color: AppTheme.textSecondary.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No notifications yet.\nTap ⚡ above to check reminders.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          color: AppTheme.forestSpruce,
                          onRefresh: _loadNotifications,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: _notifications.length,
                            itemBuilder: (context, index) {
                              final n = _notifications[index] as Map<String, dynamic>;
                              final id = (n['_id'] ?? '').toString();
                              final title = (n['title'] ?? n['type'] ?? 'Reminder').toString();
                              final message = (n['message'] ?? '').toString();
                              final isRead = n['isRead'] == true;
                              final rawDate = (n['createdAt'] ?? '').toString();
                              final dateStr = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Material(
                                  color: isRead ? AppTheme.cardSurface : const Color(0xFFE7F0EC),
                                  clipBehavior: Clip.antiAlias,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: BorderSide(
                                      color: isRead
                                          ? const Color(0xFFDCE6E2)
                                          : AppTheme.forestSpruce.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: ListTile(
                                    onTap: isRead ? null : () => _markAsRead(id),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    leading: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: isRead
                                            ? AppTheme.textSecondary.withValues(alpha: 0.1)
                                            : AppTheme.apricotAccent.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        isRead ? Icons.notifications_none : Icons.notifications_active,
                                        color: isRead ? AppTheme.textSecondary : AppTheme.apricotAccent,
                                        size: 20,
                                      ),
                                    ),
                                    title: Text(
                                      title,
                                      style: TextStyle(
                                        fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                                        fontSize: 14,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '$message\n$dateStr',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    isThreeLine: true,
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: AppTheme.apricotAccent,
                                        size: 20,
                                      ),
                                      onPressed: () => _deleteNotification(id),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ),
    );
  }
}
