p = 'lib/screens/profile_screen.dart'
s = open(p, encoding='utf-8').read()

# 1. نزيدو الدالة بعد _logout
old_logout_end = """    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {"""

new_logout_end = """    if (!mounted) return;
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
            style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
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
  Widget build(BuildContext context) {"""

if old_logout_end not in s:
    print('ERR: _logout end not found')
    exit(1)
s = s.replace(old_logout_end, new_logout_end, 1)

# 2. نزيدو الزر بعد زر الخروج
old_btn = """              SizedBox(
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
                      style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                ),
              ),"""

new_btn = old_btn + """
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: TextButton.icon(
                  onPressed: _deleteAccount,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.withValues(alpha: 0.8),
                  ),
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
              ),"""

if old_btn not in s:
    print('ERR: logout button not found')
    exit(1)
s = s.replace(old_btn, new_btn, 1)

open(p, 'w', encoding='utf-8').write(s)
print('OK - both changes applied')
