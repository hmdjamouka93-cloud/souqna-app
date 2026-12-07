import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'language_service.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static User? get currentUser => _auth.currentUser;
  static bool get isLoggedIn => _auth.currentUser != null;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<UserCredential> signup({
    required String email,
    required String password,
    required String phone,
    String? name,
  }) async {
    // 1. التحقق من رقم الهاتف (كل رقم حساب واحد فقط)
    final existing = await _db
        .collection('users')
        .where('phone', isEqualTo: phone.trim())
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception('رقم الهاتف هذا مستعمل من قبل، يرجى استخدام رقم آخر.');
    }

    // 2. إنشاء الحساب
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _db.collection('users').doc(cred.user!.uid).set({
      'email': email.trim(),
      'phone': phone.trim(),
      'name': (name ?? '').trim(),
      'proTypes': <String>[],
      'storeName': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    // 3. إرسال رابط تأكيد الإيميل
    await cred.user!.sendEmailVerification();

    return cred;
  }

  static Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    // نتأكدو واش الحساب محظور
    final doc = await _db.collection('users').doc(cred.user!.uid).get();
    if (doc.exists && doc.data()?['isBlocked'] == true) {
      await _auth.signOut();
      throw Exception(LanguageService.tr('account_blocked_contact_support'));
    }

    return cred;
  }

  static Future<void> logout() async {
    await _auth.signOut();
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    final doc = await _db.collection('users').doc(u.uid).get();
    return doc.data();
  }

  static Future<void> updatePhone(String phone) async {
    final u = _auth.currentUser;
    if (u == null) return;
    await _db.collection('users').doc(u.uid).update({
      'phone': phone.trim(),
    });
  }

  /// يحدث اسم المحل/المعرض
  static Future<void> updateStoreName(String storeName) async {
    final u = _auth.currentUser;
    if (u == null) return;
    await _db.collection('users').doc(u.uid).update({
      'storeName': storeName.trim(),
    });
  }

  /// يتحقق واش المستخدم عندو نوع pro معين
  /// مثال: isProUser('showroom')
  static Future<bool> isProUser(String type) async {
    final data = await getUserData();
    if (data == null) return false;
    final list = (data['proTypes'] as List?)?.cast<String>() ?? [];
    return list.contains(type);
  }

  /// يجيب قائمة proTypes
  static Future<List<String>> getProTypes() async {
    final data = await getUserData();
    if (data == null) return [];
    return (data['proTypes'] as List?)?.cast<String>() ?? [];
  }

  static Future<int> countMyListings() async {
    final u = _auth.currentUser;
    if (u == null) return 0;
    final snap = await _db
        .collection('listings')
        .where('userId', isEqualTo: u.uid)
        .get();
    return snap.docs.length;
  }


  /// يحذف حساب المستخدم الحالي وجميع بياناته
  static Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('لا يوجد مستخدم مسجل');
    final uid = user.uid;

    // 1. حذف الإعلانات
    try {
      final ls = await _db.collection('listings').where('userId', isEqualTo: uid).get();
      for (final d in ls.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_LISTINGS_ERR: $e'); }

    // 2. حذف المتاجر
    try {
      final ss = await _db.collection('stores').where('userId', isEqualTo: uid).get();
      for (final d in ss.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_STORES_ERR: $e'); }

    // 3. حذف المعارض
    try {
      final sm = await _db.collection('showrooms').where('userId', isEqualTo: uid).get();
      for (final d in sm.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_SHOWROOMS_ERR: $e'); }

    // 4. حذف المفضلة
    try {
      final fv = await _db.collection('favorites').where('userId', isEqualTo: uid).get();
      for (final d in fv.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_FAVS_ERR: $e'); }

    // 5. حذف الإعجابات
    try {
      final pl = await _db.collection('product_likes').where('userId', isEqualTo: uid).get();
      for (final d in pl.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_LIKES_ERR: $e'); }

    // 6. حذف التقييمات
    try {
      final rt = await _db.collection('ratings').where('userId', isEqualTo: uid).get();
      for (final d in rt.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_RATINGS_ERR: $e'); }

    // 7. حذف التعليقات
    try {
      final cm = await _db.collection('comments').where('userId', isEqualTo: uid).get();
      for (final d in cm.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_COMMENTS_ERR: $e'); }

    // 8. حذف البلاغات
    try {
      final rp = await _db.collection('reports').where('userId', isEqualTo: uid).get();
      for (final d in rp.docs) { await d.reference.delete(); }
    } catch (e) { print('DELETE_REPORTS_ERR: $e'); }

    // 9. حذف وثيقة المستخدم
    try {
      await _db.collection('users').doc(uid).delete();
    } catch (e) { print('DELETE_USER_DOC_ERR: $e'); }

    // 10. حذف حساب Auth (لازم يكون آخر شي)
    await user.delete();
  }

}
