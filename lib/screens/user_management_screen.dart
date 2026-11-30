import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});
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
                final u = users[index].data() as Map<String, dynamic>;
                return ListTile(
                  title: Text(u['name'] ?? 'بدون اسم', style: TextStyle(color: AppColors.textPrimary)),
                  subtitle: Text(u['phone'] ?? u['email'] ?? '', style: TextStyle(color: AppColors.textSecondary)),
                  trailing: Text(u['role'] ?? 'user', style: TextStyle(color: AppColors.accent)),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
