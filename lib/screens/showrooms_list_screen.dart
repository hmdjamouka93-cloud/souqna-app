import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../services/language_service.dart';

import '../main.dart';
import '../services/auth_service.dart';
import '../widgets/ad_banner.dart';
import '../services/showroom_service.dart';
import '../services/auth_gate.dart';
import 'showroom_detail_screen.dart';
import 'create_showroom_screen.dart';

class ShowroomsListScreen extends StatefulWidget {
  const ShowroomsListScreen({super.key});

  @override
  State<ShowroomsListScreen> createState() => _ShowroomsListScreenState();
}

class _ShowroomsListScreenState extends State<ShowroomsListScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _myShowroom;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ShowroomService.getAllShowrooms();
    final uid = AuthService.currentUser?.uid?.trim();
    if (uid != null && uid.isNotEmpty) {
      final mine = list.where((s) => (s['userId'] ?? '').toString().trim() == uid).toList();
      _myShowroom = mine.isNotEmpty ? mine.first : null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('UID: $uid | معارضك: ${mine.length}'), duration: const Duration(seconds: 5)));
      });
    } else {
      _myShowroom = null;
    }
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _openCreateShowroom() async {
    requireAuth(context, () async {
      if (!mounted) return;
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => const CreateShowroomScreen()),
      );
      if (result == true) _load();
    }, message: LanguageService.trCategory('يجب تسجيل الدخول لإنشاء معرض'));
  }

  void _openShowroom(Map<String, dynamic> showroom) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShowroomDetailScreen(showroom: showroom),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
                appBar: AppBar(
                    elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon:  Icon(Icons.arrow_back_ios_new,
                color: AppColors.textPrimary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title:  Text(
            LanguageService.trCategory('معارض السيارات'),
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_business_outlined,
                  color: AppColors.accent),
              onPressed: _myShowroom == null ? _openCreateShowroom : () => _openShowroom(_myShowroom!),
            ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.accent,
      backgroundColor: AppColors.card,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
            const AdBanner(),
            const SizedBox(height: 12),
          // بانر "أنت صاحب معرض؟"
          GestureDetector(
            onTap: _myShowroom != null ? () => _openShowroom(_myShowroom!) : _openCreateShowroom,
            child: Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFA0285A), Color(0xFF6E1A3D)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child:  Icon(Icons.storefront,
                        color: AppColors.textPrimary, size: 24),
                  ),
                  const SizedBox(width: 12),
                   Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_myShowroom != null ? LanguageService.trCategory('معرضي') : LanguageService.trCategory('أنت صاحب معرض؟'),
                            style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.bold)),
                        SizedBox(height: 3),
                        Text(_myShowroom != null ? (_myShowroom!['name'] ?? '') : LanguageService.trCategory('أنشئ معرضك واعرض سياراتك'),
                            style: TextStyle(
                                color: AppColors.textPrimary, fontSize: 12)),
                      ],
                    ),
                  ),
                   Icon(Icons.arrow_back_ios_new,
                      color: AppColors.textPrimary, size: 16),
                ],
              ),
            ),
          ),

          if (_items.isEmpty)
             Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.storefront_outlined,
                        size: 80, color: AppColors.iconInactive),
                    SizedBox(height: 16),
                    Text(LanguageService.trCategory('لا توجد معارض بعد'),
                        style:
                            TextStyle(color: AppColors.textPrimary, fontSize: 16)),
                    SizedBox(height: 8),
                    Text(LanguageService.trCategory('كن أول صاحب معرض!'),
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
            )
          else
            ..._items.map((s) => _showroomCard(s)),
        ],
      ),
    );
  }

  Widget _showroomCard(Map<String, dynamic> showroom) {
    final logo = (showroom['logo'] ?? '').toString();
    return GestureDetector(
      onTap: () => _openShowroom(showroom),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: AppColors.accent.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.4),
                    width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: logo.isNotEmpty
                  ? CachedNetworkImage(imageUrl: logo,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => const Icon(
                          Icons.storefront,
                          color: AppColors.accent,
                          size: 30))
                  : const Icon(Icons.storefront,
                      color: AppColors.accent, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (showroom['isVip'] == true && showroom['vipExpiresAt'] is Timestamp && (showroom['vipExpiresAt'] as Timestamp).toDate().isAfter(DateTime.now()))
                        Container(
                          margin: const EdgeInsets.only(left: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                          child: const Text('VIP', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                      const Icon(Icons.verified,
                          color: AppColors.accent, size: 16),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          (showroom['name'] ?? '').toString(),
                          style:  TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                       Icon(Icons.location_on_outlined,
                          color: AppColors.textSecondary, size: 14),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          (showroom['location'] ?? '').toString(),
                          style:  TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
             Icon(Icons.arrow_back_ios_new,
                color: AppColors.textSecondary, size: 14),
          ],
        ),
      ),
    );
  }
}
