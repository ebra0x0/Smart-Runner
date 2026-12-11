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

  @override
  String get importSelectFile => 'اختيار ملف إكسيل';

  @override
  String get importFile => 'الملف';

  @override
  String get importSheet => 'ورقة العمل';

  @override
  String get importCurrentRunner => 'الموزع الحالي';

  @override
  String get importNotConfigured => 'غير مضبوط';

  @override
  String get importConfirmRunner => 'تأكيد الموزع';

  @override
  String get importTotalRows => 'إجمالي صفوف الملف';

  @override
  String get importIncludedRows => 'الصفوف المضمَّنة';

  @override
  String get importExcludedRows => 'الصفوف المستبعدة';

  @override
  String get importValidRows => 'صفوف صالحة';

  @override
  String get importInvalidRows => 'صفوف غير صالحة';

  @override
  String get importDuplicateRows => 'السجلات المكررة';

  @override
  String get importDistinctRunners => 'أكواد الموزعين المكتشفة';

  @override
  String get importHeaderMapping => 'ربط الأعمدة';

  @override
  String get importUnknown => 'غير معروف';

  @override
  String get importConfirmInvalidRows => 'استبعاد الصفوف غير الصالحة والمتابعة';

  @override
  String get importCommit => 'استيراد الملف';

  @override
  String get importing => 'جارٍ الاستيراد...';

  @override
  String get importSuccess => 'اكتمل الاستيراد';

  @override
  String get importNewCards => 'كروت جديدة';

  @override
  String get importUpdatedCards => 'كروت مُحدَّثة';

  @override
  String get importUnchangedCards => 'كروت دون تغيير';

  @override
  String get importMissingCards => 'غير موجودة في هذه اللقطة';
}
