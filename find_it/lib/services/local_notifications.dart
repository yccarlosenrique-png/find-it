import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Muestra avisos del sistema (barra de notificaciones de Android) mientras la app está abierta.
class LocalNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static int _id = 0;

  static const _channel = AndroidNotificationDetails(
    'find_it_avisos',
    'Avisos de Find It',
    channelDescription: 'Mensajes nuevos, coincidencias y alertas de búsqueda',
    importance: Importance.high,
    priority: Priority.high,
  );

  static Future<void> init() async {
    if (kIsWeb) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  static Future<void> show(String title, String body) async {
    if (!_ready) return;
    await _plugin.show(id: _id++, title: title, body: body, notificationDetails: const NotificationDetails(android: _channel));
  }
}
