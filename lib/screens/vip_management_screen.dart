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
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.card,
          title: Text(LanguageService.trCategory('إدارة VIP'), style: TextStyle(color: AppColors.textPrimary)),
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
        Expanded(child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('listings').orderBy('createdAt', descending: true).limit(50).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.accent));
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('لا توجد إعلانات', style: TextStyle(color: Colors.white)));
            }
            final listings = snapshot.data!.docs;
            return ListView.builder(
              itemCount: listings.length,
              itemBuilder: (context, index) {
                final doc = listings[index];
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
                      final data = val ? {'isVip': true, 'vipPackage': '7d', 'vipExpiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7)))} : {'isVip': false, 'vipExpiresAt': null};
                      await doc.reference.update(data);
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
      ]),
      ),
    );
  }
}
