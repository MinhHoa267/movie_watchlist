import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Thong bao cuc bo. Quyen POST_NOTIFICATIONS (Android 13+) chi duoc xin
/// o lan dau nguoi dung them phim - luc ho hieu ly do - thay vi luc mo app.
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionAsked = false;

  Future<void> init() async {
    try {
      await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ));
      _initialized = true;
    } catch (e) {
      debugPrint('Notification init failed: $e');
    }
  }

  Future<void> _askPermissionOnce() async {
    if (_permissionAsked) return;
    _permissionAsked = true;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true);
  }

  Future<void> showAdded(String title) async {
    if (!_initialized) return;
    try {
      await _askPermissionOnce();
      await _plugin.show(
        title.hashCode & 0x7fffffff,
        'Đã thêm vào danh sách',
        '"$title" đang chờ bạn xem 🎬',
        const NotificationDetails(
          android: AndroidNotificationDetails('watchlist', 'Watchlist',
              channelDescription: 'Thông báo khi thêm phim',
              importance: Importance.defaultImportance),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Notification failed: $e');
    }
  }
}
