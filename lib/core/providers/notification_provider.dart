import 'dart:async';
import 'package:flutter/material.dart';

class SystemNotification {
  final String id;
  final String category;
  final IconData icon;
  final String title;
  final String body;
  final DateTime time;
  bool isRead;

  SystemNotification({
    required this.id,
    required this.category,
    required this.icon,
    required this.title,
    required this.body,
    DateTime? time,
    this.isRead = false,
  }) : time = time ?? DateTime.now();

  String get timeAgo {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'Şimdi';
    if (diff.inMinutes < 60) return '${diff.inMinutes}dk önce';
    if (diff.inHours < 24) return '${diff.inHours}sa önce';
    return '${diff.inDays}g önce';
  }
}

class NotificationProvider extends ChangeNotifier {
  final List<SystemNotification> _notifications = [];
  final StreamController<SystemNotification> _newNotificationCtrl = StreamController.broadcast();

  List<SystemNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get hasUnread => unreadCount > 0;
  
  Stream<SystemNotification> get onNewNotification => _newNotificationCtrl.stream;

  NotificationProvider() {
    _addBootNotifications();
  }

  void _addBootNotifications() {
    addNotification(
      category: 'Sistem',
      icon: Icons.info_outline,
      title: 'BrightDash OS v2.0',
      body: 'Sistem başarıyla başlatıldı.',
    );
    addNotification(
      category: 'Güvenlik',
      icon: Icons.shield_outlined,
      title: 'Güvenlik Duvarı',
      body: 'Sandbox profilleri aktif.',
    );
    addNotification(
      category: 'Sistem',
      icon: Icons.update_outlined,
      title: 'Güncellemeler',
      body: 'Sisteminiz güncel.',
    );
  }

  void addNotification({
    required String category,
    required IconData icon,
    required String title,
    required String body,
  }) {
    final newNotif = SystemNotification(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      category: category,
      icon: icon,
      title: title,
      body: body,
    );
    _notifications.insert(0, newNotif);
    _newNotificationCtrl.add(newNotif);
    notifyListeners();
  }

  void markAllRead() {
    for (final n in _notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clearAll() {
    _notifications.clear();
    notifyListeners();
  }
}
