
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class VipPlansScreen extends StatelessWidget {
  const VipPlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.card,
          title: Text(LanguageService.trCategory('باقات VIP'), style: TextStyle(color: AppColors.textPrimary)),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('vip_packages').where('active', isEqualTo: true).snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
            final packs = snap.data!.docs;
            if (packs.isEmpty) return Center(child: Text('لا توجد باقات حالياً', style: TextStyle(color: AppColors.textPrimary)));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('اختر الباقة المناسبة لك', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                ...packs.map((pack) {
                  final d = pack.data() as Map<String, dynamic>;
                  return Card(
                    color: AppColors.card,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const Text('VIP', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                      title: Text(d['label'] ?? '', style: TextStyle(color: AppColors.textPrimary)),
                      subtitle: Text('${d['price']} دج', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                    ),
                  );
                }),
                const SizedBox(height: 20),
                Text('للاشتراك، يرجى ترقية إعلانك من صفحة الإعلان، أو معرضك من صفحة المعرض.', 
                     textAlign: TextAlign.center,
                     style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            );
          },
        ),
      ),
    );
  }
}
