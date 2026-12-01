import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'order_service.dart';
import 'language_service.dart';
import 'auth_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (details) {},
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        await androidImpl.requestNotificationsPermission();
      }
    } catch (e) {
      print('Local Notifications init error: $e');
    }

    // === Firebase Cloud Messaging Init ===
    try {
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission(alert: true, badge: true, sound: true);
      
      final token = await fcm.getToken();
      if (token != null && AuthService.currentUser != null) {
        await FirebaseFirestore.instance.collection('users').doc(AuthService.currentUser!.uid).set(
          {'fcmToken': token}, SetOptions(merge: true)
        );
      }

      FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          _saveToken();
        }
      });

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        _saveToken();
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        if (notif != null) {
          showNotification(notif.hashCode, notif.title ?? '', notif.body ?? '');
        }
      });
    } catch (e) {
      print('FCM init error: $e');
    }
  }

  static Future<void> showNotification(int id, String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'high_importance_channel', 'High Importance Notifications',
      importance: Importance.max, priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(
      id: id, 
      title: title, 
      body: body, 
      notificationDetails: details
    );
  }

  static Future<void> _saveToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && AuthService.currentUser != null) {
        await FirebaseFirestore.instance.collection('users').doc(AuthService.currentUser!.uid).set(
          {'fcmToken': token}, SetOptions(merge: true)
        );
      }
    } catch (e) {
      print('Error saving token: $e');
    }
  }

  static Future<void> checkOrderStatusChanges() async {
    try {
      final orders = await OrderService.getMyOrders();
      final prefs = await SharedPreferences.getInstance();

      for (final order in orders) {
        final id = order['id'];
        final currentStatus = order['status'];
        final productName = order['productName'];

        final lastStatus = prefs.getString('order_status_$id');

        if (lastStatus != null && lastStatus != currentStatus) {
          String body = '';
          if (currentStatus == 'confirmed') {
            body = '${LanguageService.trCategory('تم تأكيد طلبك:')} $productName';
          } else if (currentStatus == 'rejected') {
            body = '${LanguageService.trCategory('تم رفض طلبك:')} $productName';
          } else if (currentStatus == 'delivered') {
            body = '${LanguageService.trCategory('تم تسليم طلبك:')} $productName';
          }

          if (body.isNotEmpty) {
            await showNotification(
              id.hashCode,
              LanguageService.trCategory('تحديث حالة الطلب'),
              body,
            );
          }
        }
        await prefs.setString('order_status_$id', currentStatus);
      }
    } catch (e) {
      print('NOTIF_ERR: $e');
    }
  }
}
