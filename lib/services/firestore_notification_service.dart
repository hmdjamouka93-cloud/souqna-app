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

    final userSnap = await _db.collection('users').doc(user.uid).get();
    final readIds = (userSnap.data()?['readNotifIds'] as List?)?.cast<String>() ?? [];

    final list = <Map<String, dynamic>>[];
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    for (final doc in personal.docs) {
      final data = doc.data();
      final ts = data['createdAt'] as Timestamp?;
      if (ts != null && ts.toDate().isBefore(sevenDaysAgo)) continue;
      data['id'] = doc.id;
      list.add(data);
    }
    for (final doc in all.docs) {
      final data = doc.data();
      final ts = data['createdAt'] as Timestamp?;
      if (ts != null && ts.toDate().isBefore(sevenDaysAgo)) continue;
      data['id'] = doc.id;
      data['isRead'] = readIds.contains(doc.id);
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
        .get();
    final userSnap = await _db.collection('users').doc(user.uid).get();
    final readIds = (userSnap.data()?['readNotifIds'] as List?)?.cast<String>() ?? [];
    final unreadAll = all.docs.where((d) => !readIds.contains(d.id)).length;

    return personal.docs.length + unreadAll;
  }
  static Future<void> markAsRead(String docId) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final doc = await _db.collection('notifications').doc(docId).get();
    if (!doc.exists) return;
    final data = doc.data()!;
    if (data['userId'] == user.uid) {
      try {
        await _db.collection('notifications').doc(docId).update({'isRead': true});
      } catch (_) {}
    } else if (data['userId'] == 'all') {
      await _db.collection('users').doc(user.uid).set(
        {'readNotifIds': FieldValue.arrayUnion([docId])},
        SetOptions(merge: true),
      );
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

    final all = await _db
        .collection('notifications')
        .where('userId', isEqualTo: 'all')
        .get();
    final ids = all.docs.map((d) => d.id).toList();
    if (ids.isNotEmpty) {
      await _db.collection('users').doc(user.uid).set(
        {'readNotifIds': FieldValue.arrayUnion(ids)},
        SetOptions(merge: true),
      );
    }
  }

  static Stream<int> unreadCountStream() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(0);

    final controller = StreamController<int>();
    StreamSubscription? sub1;
    StreamSubscription? sub2;
    StreamSubscription? sub3;
    int count1 = 0;
    List<String> allIds = [];
    List<String> readIds = [];

    void update() {
      final unreadAll = allIds.where((id) => !readIds.contains(id)).length;
      if (!controller.isClosed) controller.add(count1 + unreadAll);
    }

    sub1 = _db
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen((snap) { count1 = snap.docs.length; update(); },
          onError: (e) => debugPrint('Err1: $e'));

    sub2 = _db
        .collection('notifications')
        .where('userId', isEqualTo: 'all')
        .snapshots()
        .listen((snap) {
          allIds = snap.docs.map((d) => d.id).toList();
          update();
        }, onError: (e) => debugPrint('Err2: $e'));

    sub3 = _db
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen((snap) {
          readIds = ((snap.data()?['readNotifIds'] as List?)?.cast<String>()) ?? [];
          update();
        }, onError: (e) => debugPrint('Err3: $e'));

    controller.onCancel = () {
      sub1?.cancel();
      sub2?.cancel();
      sub3?.cancel();
    };

    return controller.stream;
  }
}
