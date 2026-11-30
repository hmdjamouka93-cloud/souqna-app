import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class CategoryManagementScreen extends StatelessWidget {
  const CategoryManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.card,
          title: Text(LanguageService.trCategory('إدارة الأقسام'), style: TextStyle(color: AppColors.textPrimary)),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('SubCategories').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
            if (!snapshot.hasData) return const Center(child: Text('No Data'));
            final cats = snapshot.data!.docs;
            return ListView.builder(
              itemCount: cats.length,
              itemBuilder: (context, index) {
                final doc = cats[index];
                final u = doc.data() as Map<String, dynamic>;
                String imgUrl = (u['image'] ?? '').toString();
                if (imgUrl.length > 40) imgUrl = imgUrl.substring(0, 40) + '...';
                return ListTile(
                  leading: (u['image'] != null && u['image'].toString().isNotEmpty)
                      ? Image.network(u['image'], width: 40, height: 40, fit: BoxFit.cover)
                      : const Icon(Icons.image, color: Colors.grey),
                  title: Text(u['name'] ?? 'بدون اسم', style: TextStyle(color: AppColors.textPrimary)),
                  subtitle: Text(imgUrl, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _editImage(context, doc.id, u['image'] ?? '')),
                      IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteCat(doc.id)),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _editImage(BuildContext context, String docId, String currentImg) {
    final ctrl = TextEditingController(text: currentImg);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('تعديل الصورة', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: ctrl,
          style: TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(hintText: 'رابط الصورة (URL)', hintStyle: TextStyle(color: Colors.grey)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: () {
              FirebaseFirestore.instance.collection('SubCategories').doc(docId).update({'image': ctrl.text.trim()});
              Navigator.pop(ctx);
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _deleteCat(String docId) {
    FirebaseFirestore.instance.collection('SubCategories').doc(docId).delete();
  }
}
