import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class VipManagementScreen extends StatelessWidget {
  const VipManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.card,
            title: Text(LanguageService.trCategory('إدارة VIP'), style: TextStyle(color: AppColors.textPrimary)),
            bottom: const TabBar(
              labelColor: AppColors.accent,
              unselectedLabelColor: Colors.grey,
              tabs: [
                Tab(text: 'الإعلانات'),
                Tab(text: 'المعارض'),
              ],
            ),
          ),
          body: Column(children: [
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('app_settings').doc('vip').snapshots(),
              builder: (context, snap) {
                final enabled = (snap.data?.data() as Map<String,dynamic>?)?['enabled'] == true;
                return SwitchListTile(
                  title: Text(LanguageService.trCategory('تفعيل خاصية VIP في التطبيق'), style: TextStyle(color: AppColors.textPrimary)),
                  subtitle: Text(enabled ? 'مفعلة' : 'مخفية', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  value: enabled,
                  activeColor: AppColors.accent,
                  onChanged: (v) async {
                    await FirebaseFirestore.instance.collection('app_settings').doc('vip').set({'enabled': v}, SetOptions(merge: true));
                  },
                );
              },
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  // 1. الإعلانات
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('listings').orderBy('createdAt', descending: true).limit(50).snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
                      final docs = snapshot.data!.docs;
                      return ListView.builder(
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final isVip = data['isVip'] == true;
                          return ListTile(
                            leading: Icon(isVip ? Icons.star : Icons.star_border, color: isVip ? Colors.amber : Colors.grey),
                            title: Text(data['title'] ?? 'بدون عنوان', style: TextStyle(color: AppColors.textPrimary)),
                            subtitle: Text('${data['price'] ?? 0} د.ج', style: TextStyle(color: AppColors.textSecondary)),
                            trailing: Switch(
                              value: isVip,
                              activeColor: AppColors.accent,
                              onChanged: (val) async {
                                if (val) {
                                  final catName = (data['categoryName'] ?? '').toString();
                                  if (catName.isNotEmpty) {
                                    final vipSnap = await FirebaseFirestore.instance.collection('listings')
                                        .where('categoryName', isEqualTo: catName)
                                        .where('isVip', isEqualTo: true)
                                        .get();
                                    final now = DateTime.now();
                                    int activeCount = 0;
                                    for (var v in vipSnap.docs) {
                                      final exp = v.data()['vipExpiresAt'];
                                      if (exp is Timestamp && exp.toDate().isAfter(now)) activeCount++;
                                    }
                                    if (activeCount >= 10) {
                                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('وصلت للحد الأقصى: 10 إعلانات VIP في هذا القسم')));
                                      return;
                                    }
                                  }
                                }
                                final d = val ? {'isVip': true, 'vipPackage': '7d', 'vipExpiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7)))} : {'isVip': false, 'vipExpiresAt': null};
                                await doc.reference.update(d);
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                  // 2. المعارض
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('showrooms').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
                      final docs = snapshot.data!.docs;
                      return ListView.builder(
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final isVip = data['isVip'] == true;
                          return ListTile(
                            leading: Icon(isVip ? Icons.store : Icons.store_outlined, color: isVip ? Colors.amber : Colors.grey),
                            title: Text(data['name'] ?? 'بدون اسم', style: TextStyle(color: AppColors.textPrimary)),
                            subtitle: Text(data['location'] ?? '', style: TextStyle(color: AppColors.textSecondary)),
                            trailing: Switch(
                              value: isVip,
                              activeColor: AppColors.accent,
                              onChanged: (val) async {
                                final d = val ? {'isVip': true, 'vipExpiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7)))} : {'isVip': false, 'vipExpiresAt': null};
                                await doc.reference.update(d);
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
