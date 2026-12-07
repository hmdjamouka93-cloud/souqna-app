import 'package:flutter/material.dart';
import '../services/language_service.dart';
import '../main.dart';
import '../services/auth_service.dart';
import '../services/showroom_service.dart';
import 'create_showroom_screen.dart';
import 'my_orders_screen.dart';
import 'admin_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading = true;
  String? _email;
  String? _phone;
  String? _name;
  String? _storeName;
  List<String> _proTypes = [];
  Map<String, dynamic>? _showroom;
  int _count = 0;
  String? _error;

  static const _bg = Color(0xFF1E2128);
  static const _card = Color(0xFF2A2E36);
  static const _accent = Color(0xFFA0285A);
  static const _textSec = Color(0xFFB0B0B8);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final u = AuthService.currentUser;
      if (u == null) {
        if (mounted) Navigator.pop(context);
        return;
      }
      final data = await AuthService.getUserData();
      final count = await AuthService.countMyListings();
      if (!mounted) return;
      final showroom = await ShowroomService.getMyShowroom();
      if (!mounted) return;
      setState(() {
        _email = u.email;
        _phone = data?['phone'] ?? '—';
        _name = data?['name'] ?? '';
        _storeName = (data?['storeName'] ?? '').toString();
        _proTypes = (data?['proTypes'] as List?)?.cast<String>() ?? [];
        _showroom = showroom;
        _count = count;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = LanguageService.tr('err_loading_data');
        _loading = false;
      });
    }
  }

  Future<void> _openShowroom() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateShowroomScreen(existing: _showroom),
      ),
    );
    if (result == true && mounted) _load();
  }

  Future<void> _editStoreName() async {
    final ctrl = TextEditingController(text: _storeName ?? '');
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title:  Text(LanguageService.tr('store_name'),
              style: TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
          content: TextField(
            controller: ctrl,
            maxLength: 40,
            style:  TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: LanguageService.trCategory('مثال: معرض النخبة للسيارات'),
              hintStyle: TextStyle(color: _textSec),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: _textSec),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: _accent),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(LanguageService.tr('cancel'),
                  style: TextStyle(color: _textSec)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: _accent),
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child:  Text(LanguageService.tr('save'),
                  style: TextStyle(color: AppColors.textPrimary)),
            ),
          ],
        ),
      ),
    );

    if (newName == null) return;
    await AuthService.updateStoreName(newName);
    if (!mounted) return;
    setState(() => _storeName = newName);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(LanguageService.trCategory('تم تحديث اسم المحل'))),
    );
  }

  Future<void> _editPhone() async {
    final ctrl = TextEditingController(text: _phone == '—' ? '' : _phone);
    final newPhone = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title:  Text(LanguageService.tr('edit_phone'),
              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.phone,
            style:  TextStyle(color: AppColors.textPrimary),
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              hintText: '0555 12 34 56',
              hintStyle: TextStyle(color: _textSec),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: _textSec),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: _accent),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(LanguageService.tr('cancel'), style: TextStyle(color: _textSec)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _accent),
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child:  Text(LanguageService.tr('save'), style: TextStyle(color: AppColors.textPrimary)),
            ),
          ],
        ),
      ),
    );

    if (newPhone == null || newPhone.isEmpty) return;
    if (newPhone.length < 9) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(LanguageService.tr('phone_short'))),
      );
      return;
    }
    await AuthService.updatePhone(newPhone);
    if (!mounted) return;
    setState(() => _phone = newPhone);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(LanguageService.tr('phone_updated'))),
    );
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title:  Text(LanguageService.tr('logout'),
              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
          content: Text(LanguageService.tr('logout_confirm'),
              style: TextStyle(color: _textSec)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(LanguageService.tr('cancel'), style: TextStyle(color: _textSec)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(ctx, true),
              child:  Text(LanguageService.trCategory('خروج'), style: TextStyle(color: AppColors.textPrimary)),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pop(context);
  }


  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            LanguageService.currentLocale.value.languageCode == 'ar' ? 'حذف الحساب نهائياً' : 'Delete Account',
            style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
          ),
          content: Text(
            LanguageService.currentLocale.value.languageCode == 'ar'
              ? 'هل أنت متأكد؟ سيتم حذف حسابك وجميع بياناتك (الإعلانات، المتاجر، الرسائل) نهائياً ولا يمكن استرجاعها.'
              : 'Are you sure? Your account and all data will be permanently deleted and cannot be recovered.',
            style: TextStyle(color: _textSec),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(LanguageService.tr('cancel'), style: TextStyle(color: _textSec)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                LanguageService.currentLocale.value.languageCode == 'ar' ? 'حذف نهائي' : 'Delete',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await AuthService.deleteAccount();
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LanguageService.currentLocale.value.languageCode == 'ar'
              ? 'فشل حذف الحساب. تأكد من تسجيل الدخول مجدداً ثم حاول.'
              : 'Failed to delete account. Please re-login and try again.',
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
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          iconTheme:  IconThemeData(color: AppColors.textPrimary),
          title:  Text(LanguageService.tr('my_account'),
              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: _accent))
            : _error != null
                ? Center(
                    child: Text(_error!,
                        style: const TextStyle(color: Colors.redAccent)))
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 45,
                            backgroundColor: _accent.withValues(alpha: 0.2),
                            child: const Icon(Icons.person,
                                size: 50, color: _accent),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            (_name == null || _name!.isEmpty) ? LanguageService.tr('user_default') : _name!,
                            style:  TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 30),

                        _infoTile(
                          icon: Icons.email_outlined,
                          label: LanguageService.tr('email'),
                          value: _email ?? '—',
                        ),
                        const SizedBox(height: 12),
                        _infoTile(
                          icon: Icons.phone_outlined,
                          label: LanguageService.tr('phone_number'),
                          value: _phone ?? '—',
                          onEdit: _editPhone,
                        ),
                        const SizedBox(height: 12),
                        if (_proTypes.isNotEmpty) ...[
                          _infoTile(
                            icon: Icons.storefront,
                            label: LanguageService.tr('store_name'),
                            value: (_storeName == null || _storeName!.isEmpty)
                                ? LanguageService.tr('لم يُحدَّد بعد')
                                : _storeName!,
                            onEdit: _editStoreName,
                          ),
                          const SizedBox(height: 12),
                        ],
                        _infoTile(
                          icon: Icons.list_alt,
                          label: LanguageService.tr('my_ads_count'),
                          value: '$_count',
                        ),

                        if (_proTypes.contains('showroom')) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: _openShowroom,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                    color: _accent, width: 1.5),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.storefront,
                                  color: _accent),
                              label: Text(
                                _showroom == null
                                    ? LanguageService.tr('إنشاء معرضي')
                                    : LanguageService.tr('manage_my_store'),
                                style: const TextStyle(
                                    color: _accent,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MyOrdersScreen(),
                    ),
                  ),
                  icon:  Icon(Icons.receipt_long, color: AppColors.textPrimary),
                  label:  Text(LanguageService.tr('my_orders'),
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              if (AuthService.currentUser?.email == 'hmd.jamouka93@gmail.com') ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminScreen(),
                      ),
                    ),
                    icon:  Icon(Icons.admin_panel_settings, color: AppColors.textPrimary),
                    label:  Text(LanguageService.tr('admin_panel'),
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
                        SizedBox(
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: _logout,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.redAccent),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.logout, color: Colors.redAccent),
                            label: Text(LanguageService.tr('logout'),
                                style: TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                            const SizedBox(height: 12),
                            TextButton.icon(
                              onPressed: _deleteAccount,
                              icon: const Icon(Icons.delete_forever, color: Colors.red, size: 20),
                              label: Text(
                                LanguageService.currentLocale.value.languageCode == 'ar'
                                  ? 'حذف الحساب نهائياً'
                                  : 'Delete Account',
                                style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline),
                              ),
                            ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onEdit,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: _accent, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: _textSec, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style:  TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined,
                  color: _textSec, size: 20),
            ),
        ],
      ),
    );
  }
}
