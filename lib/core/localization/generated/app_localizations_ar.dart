// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مساعد الموزع';

  @override
  String get navToday => 'اليوم';

  @override
  String get navCards => 'الكروت';

  @override
  String get navFollowUps => 'المتابعات';

  @override
  String get titleRoute => 'خط السير';

  @override
  String get titleClosing => 'التقفيل';

  @override
  String get titleExcelImport => 'استيراد ملف الإكسيل';

  @override
  String get titleSettings => 'الإعدادات';

  @override
  String get menuMore => 'المزيد';

  @override
  String get placeholderBadge => 'صفحة مؤقتة';

  @override
  String get placeholderDescription =>
      'هذا القسم لم يُبنَ بعد، وسيتم تنفيذه في مرحلة لاحقة.';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get optionSystem => 'النظام';

  @override
  String get settingsTheme => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get settingsNote =>
      'هذه الاختيارات تسري حتى إغلاق التطبيق، وسيُضاف حفظها مع قاعدة البيانات المحلية.';

  @override
  String get notFoundTitle => 'الصفحة غير موجودة';

  @override
  String get notFoundAction => 'العودة إلى اليوم';

  @override
  String get errorStartup =>
      'تعذّر تشغيل التطبيق. من فضلك أغلقه ثم افتحه مرة أخرى.';

  @override
  String get errorUnexpected => 'حدث خطأ غير متوقع. حاول مرة أخرى.';
}
