import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../services/language_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../widgets/ad_banner.dart';
import 'car_detail_screen.dart';

class ListingsScreen extends StatefulWidget {
  final String subCategoryId;
  final String brandName;
  final String? categoryName;

  const ListingsScreen({
    super.key,
    required this.subCategoryId,
    required this.brandName,
    this.categoryName,
  });

  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends State<ListingsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];
  bool _vipEnabled = false;
  List<Map<String, dynamic>> _allItems = [];
  String _sortBy = 'newest';
  double? _minPrice;
  double? _maxPrice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final vipSnap = await FirebaseFirestore.instance.collection('app_settings').doc('vip').get();
      _vipEnabled = (vipSnap.data()?['enabled'] ?? false) == true;
      final query = (widget.subCategoryId.isEmpty ||
              widget.subCategoryId == 'جميع الإعلانات' ||
              widget.subCategoryId == '__all__')
          ? FirebaseFirestore.instance
              .collection('listings')
              .where('categoryName', isEqualTo: widget.categoryName)
          : FirebaseFirestore.instance
              .collection('listings')
              .where('subCategoryId', isEqualTo: widget.subCategoryId);

      final snap = await query.get();
      final list = snap.docs.map((d) {
        final x = d.data();
        return {
          'id': d.id,
          'title': (x['title'] ?? '').toString(),
          'price': x['price'] ?? 0,
          'location': (x['location'] ?? '').toString(),
          'description': (x['description'] ?? '').toString(),
          'images': (x['images'] as List?)?.cast<String>() ?? <String>[],
          'userId': (x['userId'] ?? '').toString(),
          'phone': (x['phone'] ?? '').toString(),
          'commentsCount': (x['commentsCount'] ?? 0) as int,
          'views': (x['views'] ?? 0) as int,
          'storeName': (x['storeName'] ?? '').toString(),
          'isPro': (x['isPro'] ?? false) as bool,
              'isVip': (x['isVip'] ?? false) as bool,
              'vipExpiresAt': x['vipExpiresAt'],
              'vipPackage': (x['vipPackage'] ?? '').toString(),
          'details': x['details'],
          'createdAt': x['createdAt'],
        };
      }).toList();

      // ترتيب: VIP أولاً (الأقرب انتهاءً)، ثم غير VIP حسب الأحدث
    final now = DateTime.now();
    bool isVipActive(Map<String,dynamic> m) {
      if (!_vipEnabled) return false;
      if (m['isVip'] != true) return false;
      final e = m['vipExpiresAt'];
      if (e is Timestamp) return e.toDate().isAfter(now);
      return false;
    }
    list.sort((a, b) {
      final va = isVipActive(a); final vb = isVipActive(b);
      if (va != vb) return va ? -1 : 1;
      if (va && vb) {
        final ea=(a['vipExpiresAt'] as Timestamp).toDate();
        final eb=(b['vipExpiresAt'] as Timestamp).toDate();
        return ea.compareTo(eb);
      }
      final ta=a['createdAt'] as Timestamp?; final tb=b['createdAt'] as Timestamp?;
      if (ta==null && tb==null) return 0;
      if (ta==null) return 1;
      if (tb==null) return -1;
      return tb.compareTo(ta);
    });

      if (!mounted) return;
      setState(() {
        _allItems = list;
        _loading = false;
      });
      _applyFilters();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  bool _isVipItem(Map<String, dynamic> m) {
    if (!_vipEnabled) return false;
    if (m['isVip'] != true) return false;
    final e = m['vipExpiresAt'];
    if (e is Timestamp) return e.toDate().isAfter(DateTime.now());
    return false;
  }

  void _applyFilters() {
    List<Map<String, dynamic>> filtered = List.from(_allItems);

    if (_minPrice != null) {
      filtered = filtered.where((item) {
        final p = item['price'] ?? 0;
        return (p is int ? p : int.tryParse(p.toString()) ?? 0) >= _minPrice!;
      }).toList();
    }

    if (_maxPrice != null) {
      filtered = filtered.where((item) {
        final p = item['price'] ?? 0;
        return (p is int ? p : int.tryParse(p.toString()) ?? 0) <= _maxPrice!;
      }).toList();
    }

    if (_sortBy == 'price_asc') {
      filtered.sort((a, b) =>
          (int.tryParse(a['price'].toString()) ?? 0)
              .compareTo(int.tryParse(b['price'].toString()) ?? 0));
    } else if (_sortBy == 'price_desc') {
      filtered.sort((a, b) =>
          (int.tryParse(b['price'].toString()) ?? 0)
              .compareTo(int.tryParse(a['price'].toString()) ?? 0));
    } else {
      filtered.sort((a, b) {
        final ta = a['createdAt'] as Timestamp?;
        final tb = b['createdAt'] as Timestamp?;
        if (ta == null && tb == null) return 0;
        if (ta == null) return 1;
        if (tb == null) return -1;
        return tb.compareTo(ta);
      });
    }

    setState(() {
      // VIP دايماً فوق (الأقرب انتهاءً)، ثم الباقي حسب الفلتر
    filtered.sort((a, b) {
      final va = _isVipItem(a); final vb = _isVipItem(b);
      if (va != vb) return va ? -1 : 1;
      if (va && vb) {
        final ea = (a['vipExpiresAt'] as Timestamp).toDate();
        final eb = (b['vipExpiresAt'] as Timestamp).toDate();
        return ea.compareTo(eb);
      }
      return 0;
    });
    _items = filtered;
    });
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
            isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                  left: 16,
                  right: 16,
                  top: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   Text(LanguageService.trCategory('الفلترة بالسعر'),
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                          child: _sheetTextField('${LanguageService.trCategory('من')} (${LanguageService.currency()})', _minPrice, (v) {
                        _minPrice = double.tryParse(v);
                      })),
                      const SizedBox(width: 8),
                      Expanded(
                          child: _sheetTextField('${LanguageService.trCategory('إلى')} (${LanguageService.currency()})', _maxPrice, (v) {
                        _maxPrice = double.tryParse(v);
                      })),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyFilters();
                    },
                    child:  Text(LanguageService.trCategory('تطبيق الفلترة'),
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _sheetTextField(
      String hint, double? initialValue, Function(String) onChanged) {
    return Container(
      decoration: BoxDecoration(
          color: AppColors.card, borderRadius: BorderRadius.circular(10)),
      child: TextField(
        onChanged: onChanged,
        keyboardType: TextInputType.number,
        style:  TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: LanguageService.trCategory(hint),
          hintStyle:  TextStyle(color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }

  void _openDetail(Map<String, dynamic> item) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CarDetailScreen(ad: item)),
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
          title: Text(LanguageService.trCategory(widget.brandName),
              style:  TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.accent));
    }

    if (_items.isEmpty) {
      return Column(
        children: [
          const SizedBox(height: 16),
          const AdBanner(),
          const SizedBox(height: 16),
           Expanded(
            child: Center(
              child: Text(LanguageService.trCategory('لا توجد إعلانات'),
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16)),
            ),
          ),
        ],
      );
    }

    final int chunkSize = 14;
    final List<Widget> slivers = [
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 16, bottom: 8),
          child: AdBanner(),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text(LanguageService.trCategory('الأحدث'),
                            style: TextStyle(fontSize: 12)),
                        selected: _sortBy == 'newest',
                        selectedColor: AppColors.accent,
                        labelStyle: TextStyle(
                            color: _sortBy == 'newest'
                                ? AppColors.textPrimary
                                : AppColors.textSecondary),
                        onSelected: (v) {
                          setState(() => _sortBy = 'newest');
                          _applyFilters();
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(LanguageService.trCategory('الأرخص'),
                            style: TextStyle(fontSize: 12)),
                        selected: _sortBy == 'price_asc',
                        selectedColor: AppColors.accent,
                        labelStyle: TextStyle(
                            color: _sortBy == 'price_asc'
                                ? AppColors.textPrimary
                                : AppColors.textSecondary),
                        onSelected: (v) {
                          setState(() => _sortBy = 'price_asc');
                          _applyFilters();
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(LanguageService.trCategory('الأغلى'),
                            style: TextStyle(fontSize: 12)),
                        selected: _sortBy == 'price_desc',
                        selectedColor: AppColors.accent,
                        labelStyle: TextStyle(
                            color: _sortBy == 'price_desc'
                                ? AppColors.textPrimary
                                : AppColors.textSecondary),
                        onSelected: (v) {
                          setState(() => _sortBy = 'price_desc');
                          _applyFilters();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _showFilterSheet,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child:
                      const Icon(Icons.tune, color: AppColors.accent, size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    ];

    // VIP heroes (أول 3)
    int vipHeroCount = 0;
    final nowTs = DateTime.now();
    for (int i = 0; i < _items.length && vipHeroCount < 3 && _vipEnabled; i++) {
      final m = _items[i];
      if (m['isVip'] != true) break;
      final e = m['vipExpiresAt'];
      if (e is Timestamp && e.toDate().isAfter(nowTs)) { vipHeroCount++; } else { break; }
    }
    for (int i = 0; i < vipHeroCount; i++) {
      slivers.add(SliverToBoxAdapter(child: _vipHeroCard(_items[i])));
    }

    for (int i = vipHeroCount; i < _items.length; i += chunkSize) {
      final int end =
          (i + chunkSize < _items.length) ? i + chunkSize : _items.length;
      final int count = end - i;

      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.75,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _listingCard(_items[i + index]),
              childCount: count,
            ),
          ),
        ),
      );

      if (end < _items.length) {
        slivers.add(
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: AdBanner(),
            ),
          ),
        );
      }
    }

    return CustomScrollView(
      slivers: slivers,
    );
  }

  Widget _vipHeroCard(Map<String, dynamic> item) {
    final images = (item['images'] as List<String>?) ?? [];
    final img = images.isNotEmpty ? images.first : '';
    final title = (item['title'] ?? '').toString();
    final price = item['price'] ?? 0;
    final store = (item['storeName'] ?? '').toString();
    return GestureDetector(
      onTap: () => _openDetail(item),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        height: 200,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            img.isEmpty
                ? Container(color: AppColors.card, child: const Icon(Icons.directions_car, color: Colors.grey, size: 60))
                : CachedNetworkImage(imageUrl: img, fit: BoxFit.cover),
            Container(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withValues(alpha: 0.8)]))),
            Positioned(top: 10, left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(20)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.star, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text('VIP', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ]),
              ),
            ),
            Positioned(bottom: 10, left: 12, right: 12,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(children: [
                  Text('$price دج', style: const TextStyle(color: Colors.amber, fontSize: 15, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  if (store.isNotEmpty) Flexible(child: Text(store, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12))),
                ]),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listingCard(Map<String, dynamic> item) {
    final images = item['images'] as List<String>;
    final img = images.isNotEmpty ? images.first : '';

    return GestureDetector(
      onTap: () => _openDetail(item),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  img.isEmpty
                      ? Container(
                          color: AppColors.card,
                          child:  Icon(Icons.directions_car,
                              color: AppColors.textSecondary.withValues(alpha: 0.24), size: 40),
                        )
                      : CachedNetworkImage(
                          imageUrl: img,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => Container(
                            color: AppColors.card,
                            child:  Icon(Icons.directions_car,
                                color: AppColors.textSecondary.withValues(alpha: 0.24), size: 40),
                          ),
                        ),
                  if (_vipEnabled && item['isVip'] == true && item['vipExpiresAt'] is Timestamp && (item['vipExpiresAt'] as Timestamp).toDate().isAfter(DateTime.now()))
                  Positioned(
                    top: 6, left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(6)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.star, color: Colors.white, size: 10),
                        SizedBox(width: 2),
                        Text('VIP', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  ),
                if (item['isPro'] == true &&
                      (item['storeName'] ?? '').toString().isNotEmpty)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.verified,
                                color: AppColors.accent, size: 12),
                            SizedBox(width: 3),
                            Text('Pro',
                                style: TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item['title'],
                    style:  TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item['price']} ${LanguageService.currency()}',
                    style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                       Icon(Icons.location_on_outlined,
                          color: AppColors.textSecondary, size: 12),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          item['location'],
                          style:  TextStyle(
                              color: AppColors.textSecondary, fontSize: 10),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
