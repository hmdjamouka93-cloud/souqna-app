import 'package:flutter/material.dart';
import '../main.dart';
import '../services/language_service.dart';
class VipManagementScreen extends StatelessWidget {
  const VipManagementScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(backgroundColor: AppColors.card, title: Text(LanguageService.trCategory('إدارة VIP'), style: TextStyle(color: AppColors.textPrimary))),
        body: const Center(child: Text('قيد التطوير...', style: TextStyle(color: Colors.white))),
      ),
    );
  }
}