import 'package:cached_network_image/cached_network_image.dart';
import '../services/language_service.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../services/auth_service.dart';
import '../services/cloudinary_service.dart';

class AddListingScreen extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  final String? subCategoryId;
  final String? subCategoryName;
  final Map<String, dynamic>? existingListing;
  const AddListingScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
    this.subCategoryId,
    this.subCategoryName,
    this.existingListing,
  });

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _locCtrl = TextEditingController();

  final _picker = ImagePicker();
  final List<File> _images = [];
  final List<String> _existingImageUrls = [];
  bool _loading = false;
  String? _error;

  bool get _isEdit => widget.existingListing != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final x = widget.existingListing!;
      _titleCtrl.text = (x['title'] ?? '').toString();
      _descCtrl.text = (x['description'] ?? '').toString();
      _priceCtrl.text = (x['price'] ?? 0).toString();
      _locCtrl.text = (x['location'] ?? '').toString();
      final imgs = (x['images'] as List?)?.cast<String>() ?? [];
      _existingImageUrls.addAll(imgs);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_images.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(LanguageService.tr('max_5_images'))),
      );
      return;
    }
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1280,
    );
    if (picked == null) return;
    setState(() => _images.add(File(picked.path)));
  }

  void _removeImage(int i) {
    setState(() => _images.removeAt(i));
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final price = int.tryParse(_priceCtrl.text.trim()) ?? 0;
    final loc = _locCtrl.text.trim();

    if (title.isEmpty) {
      setState(() => _error = LanguageService.trCategory('أدخل عنوان الإعلان'));
      return;
    }
    if (price <= 0) {
      setState(() => _error = LanguageService.trCategory('أدخل سعراً صحيحاً'));
      return;
    }
    if (loc.isEmpty) {
      setState(() => _error = LanguageService.trCategory('أدخل الموقع'));
      return;
    }
    if (_images.isEmpty) {
      setState(() => _error = LanguageService.trCategory('أضف صورة واحدة على الأقل'));
      return;
    }

    final user = AuthService.currentUser;
    if (user == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // 1. رفع الصور الجديدة على Cloudinary (إذا كاين)
      final newUrls = _images.isEmpty
          ? <String>[]
          : await CloudinaryService.uploadImages(_images);

      // نجمعو الصور القديمة + الجديدة
      final allUrls = [..._existingImageUrls, ...newUrls];

      if (allUrls.isEmpty) {
        setState(() {
          _error = LanguageService.trCategory('أضف صورة واحدة على الأقل');
          _loading = false;
        });
        return;
      }

      // 2. جيب بيانات المستخدم من Firestore
      final userData = await AuthService.getUserData();
      final phone = (userData?['phone'] ?? '').toString();
      final storeName = (userData?['storeName'] ?? '').toString();
      final proTypes = (userData?['proTypes'] as List?)?.cast<String>() ?? [];

      // 3. لا نطلب إنشاء معرض لإضافة إعلان عادي
      String showroomId = '';
      String finalStoreName = storeName;

      if (_isEdit) {
        // ===== وضع التعديل =====
        final id = (widget.existingListing!['id'] ?? '').toString();
        await FirebaseFirestore.instance
            .collection('listings')
            .doc(id)
            .update({
          'title': title,
          'description': desc,
          'price': price,
          'location': loc,
          'images': allUrls,
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(LanguageService.tr('ad_updated_success'))),
        );
      } else {
        // ===== وضع الإضافة =====
        await FirebaseFirestore.instance.collection('listings').add({
          'title': title,
          'description': desc,
          'price': price,
          'location': loc,
          'images': allUrls,
          'userId': user.uid,
          'phone': phone,
          'subCategoryId': widget.subCategoryId ?? '',
          'categoryName': widget.categoryName,
          'showroomId': showroomId,
          'createdAt': FieldValue.serverTimestamp(),
          'views': 0,
          'commentsCount': 0,
          'likes': 0,
          'storeName': finalStoreName,
          'isPro': userData?['isProAccount'] == true,
          'proTypes': proTypes,
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(LanguageService.tr('ad_published_success'))),
        );
      }

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _isEdit
            ? LanguageService.trCategory('خطأ في التعديل، حاول مرة أخرى')
            : LanguageService.trCategory('خطأ في النشر، حاول مرة أخرى');
        _loading = false;
      });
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
            icon:  Icon(Icons.close, color: AppColors.textPrimary, size: 22),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            _isEdit ? LanguageService.tr('edit_ad') : LanguageService.trCategory(widget.categoryName),
            style:  TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _label('${LanguageService.tr('images')} (${_images.length}/5)'),
              const SizedBox(height: 8),
              _imagesGrid(),
              const SizedBox(height: 18),

              _label(LanguageService.tr('ad_title')),
              _textField(_titleCtrl, LanguageService.tr('ad_title_hint')),
              const SizedBox(height: 16),

              _label(LanguageService.tr('description')),
              _textField(_descCtrl, LanguageService.tr('description_hint'), maxLines: 4),
              const SizedBox(height: 16),

              _label(LanguageService.tr('price_dzd')),
              _textField(_priceCtrl, '0',
                  keyboard: TextInputType.number, ltr: true),
              const SizedBox(height: 16),

              _label(LanguageService.tr('location')),
              _textField(_locCtrl, LanguageService.trCategory('المدينة أو الولاية...')),
              const SizedBox(height: 20),

              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ?  SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: AppColors.textPrimary,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          _isEdit ? LanguageService.tr('save_edits') : LanguageService.tr('publish_ad'),
                          style:  TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagesGrid() {
    final totalCount = _images.length + _existingImageUrls.length;
    return SizedBox(
      height: 100,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          // الصور القديمة
          ...List.generate(_existingImageUrls.length, (i) {
            return Stack(
              children: [
                Container(
                  width: 100,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: CachedNetworkImage(imageUrl: 
                    _existingImageUrls[i],
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => Container(
                      color: AppColors.card,
                      child:  Icon(Icons.broken_image,
                          color: AppColors.textSecondary.withValues(alpha: 0.24), size: 30),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => setState(
                        () => _existingImageUrls.removeAt(i)),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child:  Icon(Icons.close,
                          color: AppColors.textPrimary, size: 14),
                    ),
                  ),
                ),
              ],
            );
          }),
          if (totalCount < 5)
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 100,
                margin: const EdgeInsets.only(left: 8),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined,
                        color: AppColors.accent, size: 28),
                    SizedBox(height: 6),
                    Text(LanguageService.trCategory('إضافة صورة'),
                        style: TextStyle(
                            color: AppColors.accent, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ...List.generate(_images.length, (i) {
            return Stack(
              children: [
                Container(
                  width: 100,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.file(
                    _images[i],
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => _removeImage(i),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child:  Icon(Icons.close,
                          color: AppColors.textPrimary, size: 14),
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(LanguageService.trCategory(t),
          style:  TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Widget _textField(
    TextEditingController c,
    String hint, {
    int maxLines = 1,
    TextInputType? keyboard,
    bool ltr = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        keyboardType: keyboard,
        textDirection: ltr ? TextDirection.ltr : (LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr),
        style:  TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: LanguageService.trCategory(hint),
          hintStyle:  TextStyle(
              color: AppColors.textSecondary, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
              vertical: 16, horizontal: 14),
        ),
      ),
    );
  }
}
