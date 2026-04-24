import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class NotificationProvider extends ChangeNotifier {
  final _api = ApiService();
  List<NotificationModel> _notifications = [];
  bool _loading = false;
  String? _error;
  String? get error => _error;

  List<NotificationModel> get notifications => _notifications;
  bool get loading => _loading;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> fetchNotifications() async {
    _loading = true;
    notifyListeners();
    try {
      _notifications = await _api.getNotifications();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> markRead(int id) async {
    await _api.markNotificationRead(id);
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = NotificationModel(
        id: _notifications[idx].id,
        userId: _notifications[idx].userId,
        title: _notifications[idx].title,
        body: _notifications[idx].body,
        type: _notifications[idx].type,
        referenceId: _notifications[idx].referenceId,
        isRead: true,
        createdAt: _notifications[idx].createdAt,
      );
      notifyListeners();
    }
  }
}
