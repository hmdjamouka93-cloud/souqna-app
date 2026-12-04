import 'package:cloud_firestore/cloud_firestore.dart';

class VipService {
  static Stream<bool> isVipEnabledStream() {
    return FirebaseFirestore.instance
        .collection('app_settings')
        .doc('vip')
        .snapshots()
        .map((snap) => (snap.data()?['enabled'] ?? false) == true);
  }
}
