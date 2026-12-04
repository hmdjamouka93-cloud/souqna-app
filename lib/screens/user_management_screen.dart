import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  Future<void> _togglePro(BuildContext context, String uid, bool current) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).update({'isProAccount': !current});
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(!current ? 'تم منح شارة PRO' : 'تم سحب شارة PRO'),
        backgroundColor: AppColors.accent,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.card,
          title: Text(LanguageService.trCategory('إدارة المستخدمين'), style: TextStyle(color: AppColors.textPrimary)),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.accent));
            }
            if (!snapshot.hasData) return const Center(child: Text('No Data'));
            final users = snapshot.data!.docs;
            return ListView.builder(
              itemCount: users.length,
              itemBuilder: (context, index) {
                final doc = users[index];
                final u = doc.data() as Map<String, dynamic>;
                final isPro = u['isProAccount'] == true;
                return ListTile(
                  title: Row(children: [
                    Flexible(child: Text(u['name'] ?? 'بدون اسم', style: TextStyle(color: AppColors.textPrimary), overflow: TextOverflow.ellipsis)),
                    if (isPro) Container(
                      margin: const EdgeInsetsDirectional.only(start: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                      child: const Text('PRO', style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                  subtitle: Text(u['phone'] ?? u['email'] ?? '', style: TextStyle(color: AppColors.textSecondary)),
                  trailing: IconButton(
                    icon: Icon(isPro ? Icons.verified : Icons.verified_outlined, color: isPro ? Colors.amber : Colors.grey),
                    tooltip: isPro ? 'سحب PRO' : 'منح PRO',
                    onPressed: () => _togglePro(context, doc.id, isPro),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
