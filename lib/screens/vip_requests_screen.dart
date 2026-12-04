import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class VipRequestsScreen extends StatelessWidget {
  const VipRequestsScreen({super.key});

  Future<void> _approve(BuildContext ctx, DocumentSnapshot req) async {
    final d = req.data() as Map<String, dynamic>;
    final type = (d['type'] ?? 'listing').toString();
    final listingId = d['listingId'];
    final days = (d['days'] ?? 7) as int;
    final exp = Timestamp.fromDate(DateTime.now().add(Duration(days: days)));

    // إذا كان الطلب تاع معرض
    if (type == 'showroom') {
      final sRef = FirebaseFirestore.instance.collection('showrooms').doc(listingId);
      final sSnap = await sRef.get();
      if (!sSnap.exists) return;
      await sRef.update({
        'isVip': true,
        'vipPackage': d['packageId'],
        'vipExpiresAt': exp,
      });
      await req.reference.update({'status': 'approved', 'approvedAt': FieldValue.serverTimestamp()});
      return;
    }

    if (type == 'store') { final stRef = FirebaseFirestore.instance.collection('stores').doc(listingId); final stSnap = await stRef.get(); if (!stSnap.exists) return; await stRef.update({'isVip': true, 'vipPackage': d['packageId'], 'vipExpiresAt': exp}); await req.reference.update({'status': 'approved', 'approvedAt': FieldValue.serverTimestamp()}); return; }

// إذا كان الطلب تاع إعلان
    final listingRef = FirebaseFirestore.instance.collection('listings').doc(listingId);
    final listingSnap = await listingRef.get();
    if (!listingSnap.exists) return;

    final catName = (listingSnap.data()?['categoryName'] ?? '').toString();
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
        if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('وصلت للحد الأقصى: 10 إعلانات VIP في هذا القسم')));
        return;
      }
    }

    await listingRef.update({
      'isVip': true,
      'vipPackage': d['packageId'],
      'vipExpiresAt': exp,
    });
    await req.reference.update({'status': 'approved', 'approvedAt': FieldValue.serverTimestamp()});
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(backgroundColor: AppColors.card,
          title: Text(LanguageService.trCategory('طلبات VIP'), style: TextStyle(color: AppColors.textPrimary))),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('vip_requests')
            .where('status', isEqualTo: 'pending').snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
            final reqs = snap.data!.docs;
            if (reqs.isEmpty) return Center(child: Text(LanguageService.trCategory('لا توجد طلبات'), style: TextStyle(color: AppColors.textPrimary)));
            return ListView.builder(
              itemCount: reqs.length,
              itemBuilder: (_, i) {
                final r = reqs[i];
                final d = r.data() as Map<String, dynamic>;
                return Card(color: AppColors.card, margin: const EdgeInsets.all(8),
                  child: Padding(padding: const EdgeInsets.all(12), child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d['listingTitle'] ?? '', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('${d['label'] ?? ''} — ${d['price'] ?? 0} دج', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                          onPressed: () => _approve(context, r),
                          child: const Text('موافقة', style: TextStyle(color: Colors.white)),
                        )),
                        const SizedBox(width: 8),
                        Expanded(child: OutlinedButton(
                          onPressed: () => r.reference.update({'status': 'rejected'}),
                          child: const Text('رفض', style: TextStyle(color: Colors.redAccent)),
                        )),
                      ]),
                    ],
                  )),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
