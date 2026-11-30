import 'package:cached_network_image/cached_network_image.dart';
import '../services/language_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../widgets/ad_banner.dart';
import 'add_listing_screen.dart';
import 'listings_screen.dart';
import 'create_car_listing_screen.dart';

class BrandChooserScreen extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  final bool isAddMode;
  const BrandChooserScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
    this.isAddMode = false,
  });

  @override
  State<BrandChooserScreen> createState() => _BrandChooserScreenState();
}

class _BrandChooserScreenState extends State<BrandChooserScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('SubCategories')
          .get();

      final list = <Map<String, dynamic>>[];
      for (final d in snap.docs) {
        final x = d.data();
        final catId = (x['categoryId'] ?? '').toString().trim();
        if (catId == widget.categoryName.trim()) {
          list.add({
            'id': d.id,
            'name': (x['name'] ?? '').toString().trim(),
            'image': (x['image'] ?? '').toString(),
            'order': x['order'] ?? 0,
          });
        }
      }

      // نرتبو بأمان (order ممكن يكون String ولا num)
      list.sort((a, b) {
        final oa = a['order'];
        final ob = b['order'];
        final na = oa is num ? oa.toInt() : int.tryParse(oa.toString()) ?? 0;
        final nb = ob is num ? ob.toInt() : int.tryParse(ob.toString()) ?? 0;
        return na.compareTo(nb);
      });

      // نزيدو "جميع الإعلانات" في الأول
      bool hasAll = list.any((e) => e['name'] == 'جميع الإعلانات');
        if (!hasAll) {
          list.insert(0, {
            'id': '__all__',
            'name': 'جميع الإعلانات',
            'image': '',
            'order': -1,
          });
        } else {
          for (var item in list) {
            if (item['name'] == 'جميع الإعلانات') {
              item['id'] = '__all__';
            }
          }
        }

      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _pickBrand(Map<String, dynamic> brand) {
    final id = (brand['id'] ?? '').toString();
    final name = (brand['name'] ?? '').toString();

    if (widget.isAddMode) {
      // وضع الإضافة
      if (id == '__all__') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(LanguageService.trCategory('يجب اختيار الماركة للنشر'))),
        );
        return;
      }
      if (['سيارات', 'شاحنات', 'حافلات', 'دراجات'].contains(widget.categoryName)) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CreateCarListingScreen(
              categoryName: widget.categoryName,
              brandName: name,
              subCategoryId: id,
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddListingScreen(
              categoryId: widget.categoryId,
              categoryName: widget.categoryName,
              subCategoryId: id,
              subCategoryName: name,
            ),
          ),
        );
      }
    } else {
      // وضع العرض (كما كان)
      if (id == '__all__') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ListingsScreen(
              subCategoryId: '',
              brandName: name,
              categoryName: widget.categoryName,
            ),
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ListingsScreen(
            subCategoryId: id,
            brandName: name,
            categoryName: widget.categoryName,
          ),
        ),
      );
    }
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
                color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            '${LanguageService.tr('choose_type')} - ${LanguageService.trCategory(widget.categoryName)}',
            style:  TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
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

    if (_items.isEmpty) {
      return  Center(
        child: Text(
          LanguageService.tr('no_categories'),
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );
    }

    return Column(
      children: [
        const SizedBox(height: 16),
        const AdBanner(),
         Padding(
          padding: EdgeInsets.only(top: 16, right: 16, left: 16),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(LanguageService.tr('subcategories'), style: TextStyle(color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (_, i) => _brandCard(_items[i]),
          ),
        ),
      ],
    );
  }


  Widget _brandCard(Map<String, dynamic> brand) {
    final imageUrl = (brand['image'] ?? '').toString();
    final brandName = LanguageService.trCategory((brand['name'] ?? '').toString().trim());
    final rawName = (brand['name'] ?? '').toString();
    double imgPadding = 24.0;
    if (rawName.contains('ايفون') || rawName.contains('شاومي') || rawName.contains('هواوي') || rawName.contains('ايباد') || rawName.contains('اخرى') || rawName.contains('iPhone') || rawName.contains('Xiaomi') || rawName.contains('Huawei') || rawName.contains('iPad') || rawName.contains('Other')) {
      imgPadding = 42.0;
    }
    if (rawName.contains('فورتينغ') || rawName.contains('دونغ')) {
      imgPadding = 12.0;
    }
    String displayName = brandName;
    if (displayName.contains('سيارات أخرى') || displayName.contains('سيارات اخري')) displayName = 'Other Cars';

    // إلا كاين صورة → Stack (صورة + نص فوقها)
    if (imageUrl.isNotEmpty) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _pickBrand(brand),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF2A2E36),
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(padding: EdgeInsets.all(imgPadding), child: CachedNetworkImage(imageUrl: 
                  imageUrl,
                  fit: BoxFit.contain,
                  errorWidget: (_, _, _) => Container(
                    color: const Color(0xFF2A2E36),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(displayName,
                          textAlign: TextAlign.center,
                          style:  TextStyle(
                            color: (brand['name'] ?? '').toString().contains('جميع') ? AppColors.accent : Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                )),
                // تدرج أسود في الأسفل
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.75),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  right: 4,
                  left: 4,
                  child: Text(displayName,
                    textAlign: TextAlign.center,
                    style:  TextStyle(
                      color: (brand['name'] ?? '').toString().contains('جميع') ? AppColors.accent : Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(blurRadius: 4, color: Colors.black87),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // إلا ما كاينش صورة → نص في الوسط فقط
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _pickBrand(brand),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF2A2E36),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.accent.withValues(alpha: 0.2),
            ),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(displayName,
                textAlign: TextAlign.center,
                style:  TextStyle(
                  color: (brand['name'] ?? '').toString().contains('جميع') ? AppColors.accent : Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
