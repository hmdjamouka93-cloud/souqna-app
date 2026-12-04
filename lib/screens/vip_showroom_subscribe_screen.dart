import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/language_service.dart';

class VipShowroomSubscribeScreen extends StatefulWidget {
  final Map<String, dynamic> showroom;
  const VipShowroomSubscribeScreen({super.key, required this.showroom, this.type = 'showroom'});
  final String type;
  @override
  State<VipShowroomSubscribeScreen> createState() => _VipShowroomSubscribeScreenState();
}

class _VipShowroomSubscribeScreenState extends State<VipShowroomSubscribeScreen> {
  String? _selected;
  bool _sending = false;

  Future<void> _submit() async {
    if (_selected == null) return;
    setState(() => _sending = true);

    final showroomId = widget.showroom['id'];

    // 1. إذا المعرض VIP نشط ديجا
    final isVip = widget.showroom['isVip'] == true;
    final exp = widget.showroom['vipExpiresAt'];
    if (isVip && exp is Timestamp && exp.toDate().isAfter(DateTime.now())) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('هذا المعرض VIP نشط بالفعل'),
          backgroundColor: Colors.orange,
        ));
      }
      return;
    }

    // 2. إذا عندو طلب pending
    final pending = await FirebaseFirestore.instance.collection('vip_requests')
        .where('listingId', isEqualTo: showroomId) // نستعملو نفس الحقل للبحث
        .where('status', isEqualTo: 'pending')
        .get();
    if (pending.docs.isNotEmpty) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('عندك طلب في الانتظار، انتظر الموافقة'),
          backgroundColor: Colors.orange,
        ));
      }
      return;
    }

    final pack = await FirebaseFirestore.instance.collection('vip_packages').doc(_selected).get();
    final pd = pack.data()!;
    await FirebaseFirestore.instance.collection('vip_requests').add({
      'userId': widget.showroom['userId'],
      'listingId': showroomId,
      'listingTitle': widget.showroom['name'],
      'type': widget.type,
      'packageId': _selected,
      'days': pd['days'],
      'price': pd['price'],
      'label': pd['label'],
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(LanguageService.trCategory('تم إرسال طلبك، انتظر الموافقة')),
      backgroundColor: AppColors.accent,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.card,
          title: Text(LanguageService.trCategory('ترقية المعرض VIP'), style: TextStyle(color: AppColors.textPrimary)),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('vip_packages').where('active', isEqualTo: true).snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
            final packs = snap.data!.docs;
            packs.sort((a, b) => ((a.data() as Map)['days'] as int).compareTo(((b.data() as Map)['days'] as int)));
            return Column(children: [
              Padding(padding: const EdgeInsets.all(16),
                child: Text(widget.showroom['name'] ?? '', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold))),
              Expanded(child: ListView.builder(
                itemCount: packs.length,
                itemBuilder: (_, i) {
                  final d = packs[i].data() as Map<String, dynamic>;
                  final id = packs[i].id;
                  final sel = _selected == id;
                  return GestureDetector(
                    onTap: () => setState(() => _selected = id),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sel ? Colors.amber : Colors.transparent, width: 2),
                      ),
                      child: Row(children: [
                        Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off, color: sel ? Colors.amber : Colors.grey),
                        const SizedBox(width: 12),
                        Expanded(child: Text(d['label'] ?? '', style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.bold))),
                        Text('${d['price']} دج', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  );
                },
              )),
              Padding(padding: const EdgeInsets.all(16),
                child: SizedBox(width: double.infinity, child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: _selected == null || _sending ? null : _submit,
                  child: _sending ? const CircularProgressIndicator(color: Colors.white)
                    : Text(LanguageService.trCategory('إرسال الطلب'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                )),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
