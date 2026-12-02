import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreNotificationService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static Future<List<Map<String, dynamic>>> getMyNotifications() async {
    final user = _auth.currentUser;
    if (user == null) return [];

    final personal = await _db
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .get();
    final all = await _db
        .collection('notifications')
        .where('userId', isEqualTo: 'all')
        .get();

    final list = <Map<String, dynamic>>[];
    for (final doc in [...personal.docs, ...all.docs]) {
      final data = doc.data();
      data['id'] = doc.id;
      list.add(data);
    }

    list.sort((a, b) {
      final t1 = a['createdAt'] as Timestamp?;
      final t2 = b['createdAt'] as Timestamp?;
      if (t1 == null || t2 == null) return 0;
      return t2.compareTo(t1);
    });

    return list;
  }

  static Future<int> getUnreadCount() async {
    final user = _auth.currentUser;
    if (user == null) return 0;

    final personal = await _db
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('isRead', isEqualTo: false)
        .get();
    final all = await _db
        .collection('notifications')
        .where('userId', isEqualTo: 'all')
        .where('isRead', isEqualTo: false)
        .get();

    return personal.docs.length + all.docs.length;
  }
  static Future<void> markAsRead(String docId) async {
    try {
      await _db.collection('notifications').doc(docId).update({'isRead': true});
    } catch (_) {
      // تجاهل الخطأ لإشعارات 'all' (الـrules ما تسمحش للمستخدم يعدلها)
    }
  }

  static Future<void> markAllAsRead() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final personal = await _db
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('isRead', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (var doc in personal.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  static Stream<int> unreadCountStream() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(0);

    final controller = StreamController<int>();
    StreamSubscription? sub1;
    StreamSubscription? sub2;
    int count1 = 0;
    int count2 = 0;

    void update() {
      if (!controller.isClosed) controller.add(count1 + count2);
    }

    sub1 = _db
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen((snap) {
      count1 = snap.docs.length;
      update();
    }, onError: (e) => debugPrint('Err1: \$e'));

    sub2 = _db
        .collection('notifications')
        .where('userId', isEqualTo: 'all')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen((snap) {
      count2 = snap.docs.length;
      update();
    }, onError: (e) => debugPrint('Err2: \$e'));

    controller.onCancel = () {
      sub1?.cancel();
      sub2?.cancel();
    };

    return controller.stream;
  }
}
