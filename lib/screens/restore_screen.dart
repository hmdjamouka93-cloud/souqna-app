import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class RestoreScreen extends StatefulWidget {
  const RestoreScreen({super.key});
  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  Future<void> _restoreListing(DocumentSnapshot doc) async {
    final d = doc.data() as Map<String, dynamic>;
    d.remove('deletedAt');
    d.remove('expiresAt');
    await FirebaseFirestore.instance.collection('listings').doc(doc.id).set(d);
    await doc.reference.delete();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(LanguageService.trCategory('تم الاسترجاع')), backgroundColor: AppColors.accent));
  }

  Future<void> _purgeListing(DocumentSnapshot doc) async {
    await doc.reference.delete();
  }

  Future<void> _restoreStore(DocumentSnapshot doc) async {
    await doc.reference.update({'isDeleted': false, 'deletedAt': null});
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(LanguageService.trCategory('تم الاسترجاع')), backgroundColor: AppColors.accent));
  }

  Future<void> _purgeStore(DocumentSnapshot doc) async {
    await doc.reference.delete();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.card,
          title: Text(LanguageService.trCategory('الاسترجاع'), style: TextStyle(color: AppColors.textPrimary)),
          bottom: TabBar(
            controller: _tab,
            indicatorColor: AppColors.accent,
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              Tab(text: LanguageService.trCategory('الإعلانات')),
              Tab(text: LanguageService.trCategory('المتاجر')),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tab,
          children: [
            _listTab('trash_listings', _restoreListing, _purgeListing, (d) => d['title'] ?? ''),
            _listTab('stores', _restoreStore, _purgeStore, (d) => d['name'] ?? d['storeName'] ?? '',
                where: (q) => q.where('isDeleted', isEqualTo: true)),
          ],
        ),
      ),
    );
  }

  Widget _listTab(
    String collection,
    Future<void> Function(DocumentSnapshot) onRestore,
    Future<void> Function(DocumentSnapshot) onPurge,
    String Function(Map<String, dynamic>) getTitle, {
    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>>)? where,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: (where != null
              ? where(FirebaseFirestore.instance.collection(collection))
              : FirebaseFirestore.instance.collection(collection))
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
        final docs = snap.data!.docs;
        if (docs.isEmpty) return Center(
          child: Text(LanguageService.trCategory('لا يوجد شيء'), style: TextStyle(color: AppColors.textPrimary)));
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final doc = docs[i];
            final d = doc.data() as Map<String, dynamic>;
            return Card(
              color: AppColors.card,
              margin: const EdgeInsets.all(8),
              child: ListTile(
                title: Text(getTitle(d), style: TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(
                  '${LanguageService.trCategory('ينتهي')}: ${d['expiresAt'] is Timestamp ? (d['expiresAt'] as Timestamp).toDate().toString().substring(0, 16) : '—'}',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    icon: const Icon(Icons.restore, color: Colors.green),
                    tooltip: 'استرجاع',
                    onPressed: () => onRestore(doc),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                    tooltip: 'حذف نهائي',
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.card,
                          title: Text(LanguageService.trCategory('حذف نهائي؟'), style: TextStyle(color: AppColors.textPrimary)),
                          content: Text(LanguageService.trCategory('لا يمكن التراجع'), style: TextStyle(color: AppColors.textSecondary)),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                            ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                              onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
                          ],
                        ),
                      );
                      if (ok == true) await onPurge(doc);
                    },
                  ),
                ]),
              ),
            );
          },
        );
      },
    );
  }
}
