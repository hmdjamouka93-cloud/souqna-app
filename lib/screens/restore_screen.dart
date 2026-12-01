import 'package:flutter/material.dart';
import '../main.dart';
import '../services/language_service.dart';
class RestoreScreen extends StatelessWidget {
  const RestoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(backgroundColor: AppColors.card, title: Text(LanguageService.trCategory('استرجاع'), style: TextStyle(color: AppColors.textPrimary))),
        body: const Center(child: Text('قيد التطوير...', style: TextStyle(color: Colors.white))),
      ),
    );
  }
}