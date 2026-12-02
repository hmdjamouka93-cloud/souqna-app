import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class VipRequestsScreen extends StatelessWidget {
  const VipRequestsScreen({super.key});

  Future<void> _approve(BuildContext ctx, DocumentSnapshot req) async {
    final d = req.data() as Map<String, dynamic>;
    final days = (d['days'] ?? 7) as int;
    final exp = Timestamp.fromDate(DateTime.now().add(Duration(days: days)));
    await FirebaseFirestore.instance.collection('listings').doc(d['listingId']).update({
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
