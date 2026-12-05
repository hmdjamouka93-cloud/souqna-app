import 'package:flutter/material.dart';
import '../main.dart';
import '../services/language_service.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService.currentLocale.value.languageCode;
    return Directionality(
      textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.card,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            lang == 'ar' ? 'سياسة الخصوصية' : (lang == 'fr' ? 'Politique de Confidentialité' : 'Privacy Policy'),
            style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Text(
            lang == 'fr' ? _fr : (lang == 'en' ? _en : _ar),
            style: TextStyle(color: AppColors.textPrimary, fontSize: 14, height: 1.6),
          ),
        ),
      ),
    );
  }

  static const String _fr = 'Politique de Confidentialité de Souqna\n\nDernière mise à jour : Décembre 2026\n\n1. Collecte des Informations\nNous collectons les informations que vous fournissez lors de la création de votre compte (nom, email, téléphone), lors de la publication d\'annonces (images, descriptions, prix, localisation), ainsi que les messages échangés via la messagerie de l\'application.\n\n2. Utilisation des Données\nVos données sont utilisées pour :\n- Fournir et maintenir le service.\n- Assurer la sécurité (prévention de la fraude et du spam).\n- Vous envoyer des notifications.\n\n3. Partage des Données\n- Firebase (Google) pour l\'authentification, la base de données et les notifications.\n- Cloudinary pour l\'hébergement des images.\nNous ne vendons jamais vos données personnelles à des tiers.\n\n4. Vos Droits et Suppression de Compte\nVous pouvez supprimer votre compte et toutes vos données associées directement depuis l\'application ou en nous contactant.\n\n5. Enfants\nCe service ne s\'adresse pas aux enfants de moins de 13 ans.\n\n6. Contact\nPour toute question : contact@souqna.dz';

  static const String _en = 'Souqna Privacy Policy\n\nLast updated: December 2026\n\n1. Information We Collect\nWe collect information you provide when creating an account (name, email, phone), when posting listings (images, descriptions, prices, location), and messages exchanged through the app\'s chat.\n\n2. How We Use Your Data\n- Provide and maintain the service.\n- Ensure security (fraud and spam prevention).\n- Send notifications.\n\n3. Third-Party Sharing\n- Firebase (Google) for authentication, database, and notifications.\n- Cloudinary for image hosting.\nWe never sell your personal data to third parties.\n\n4. Your Rights & Account Deletion\nYou can delete your account and all associated data directly from the app or by contacting us.\n\n5. Children\nThis service is not intended for children under 13.\n\n6. Contact\nFor any questions: contact@souqna.dz';

  static const String _ar = 'سياسة الخصوصية لتطبيق سوقنا\n\nآخر تحديث: ديسمبر 2026\n\n1. المعلومات التي نجمعها\nنجمع المعلومات التي تقدمها عند إنشاء حسابك (الاسم، البريد الإلكتروني، رقم الهاتف)، وعند نشر الإعلانات (الصور، الأوصاف، الأسعار، الموقع)، بالإضافة إلى الرسائل المتبادلة عبر المحادثات داخل التطبيق.\n\n2. كيف نستخدم بياناتك\n- تقديم الخدمة والحفاظ عليها (نشر الإعلانات، المحادثات).\n- ضمان الأمان (منع الغش والسبام).\n- إرسال إشعارات تتعلق بطلباتك أو رسائلك.\n\n3. مشاركة البيانات (أطراف ثالثة)\n- Firebase (Google) للمصادقة، قاعدة البيانات، والإشعارات.\n- Cloudinary لاستضافة الصور.\nنحن لا نبيع بياناتك الشخصية لأي طرف ثالث أبداً.\n\n4. حقوقك وحذف الحساب\nلديك الحق في الوصول إلى بياناتك أو تعديلها أو حذفها. يمكنك حذف حسابك وجميع بياناتك المرتبطة به مباشرة من التطبيق أو عن طريق التواصل معنا.\n\n5. الأطفال\nهذه الخدمة غير موجهة للأطفال دون سن 13 عاماً.\n\n6. التواصل معنا\nلأي استفسارات بخصوص هذه السياسة، يرجى التواصل معنا عبر: contact@souqna.dz';
}
