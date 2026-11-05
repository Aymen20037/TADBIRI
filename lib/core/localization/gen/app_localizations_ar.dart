// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'تدبيري';

  @override
  String get appTagline => 'التدبير التجاري';

  @override
  String get navDashboard => 'الرئيسية';

  @override
  String get navSales => 'المبيعات';

  @override
  String get navProducts => 'المنتجات';

  @override
  String get navInventory => 'المخزون';

  @override
  String get navMore => 'المزيد';

  @override
  String get moreTitle => 'المزيد';

  @override
  String get morePurchases => 'المشتريات';

  @override
  String get moreCustomers => 'العملاء';

  @override
  String get moreSuppliers => 'الموردون';

  @override
  String get moreExpenses => 'المصروفات';

  @override
  String get moreCash => 'الصندوق';

  @override
  String get moreInvoices => 'الفواتير';

  @override
  String get moreReports => 'التقارير';

  @override
  String get moreSettings => 'الإعدادات';

  @override
  String get moreBackup => 'النسخ الاحتياطي';

  @override
  String get moreUsers => 'المستخدمون';

  @override
  String phaseChip(int phase) {
    return 'المرحلة $phase';
  }

  @override
  String modulePlanned(int phase) {
    return 'الوحدة مبرمجة في المرحلة $phase';
  }

  @override
  String get emptyDashboardTitle => 'لا توجد مبيعات مسجلة';

  @override
  String get emptyDashboardBody =>
      'ستعرض لوحة المعلومات رقم معاملاتك وأرباحك وديونك بعد أول عملية بيع مؤكدة. لا يتم إنشاء أي أرقام وهمية.';

  @override
  String get emptySalesTitle => 'لا توجد مبيعات';

  @override
  String get emptySalesBody =>
      'ستتوفر نقطة البيع في المرحلة 4. ستظهر المبيعات المسجلة هنا.';

  @override
  String get emptyProductsTitle => 'لا توجد منتجات';

  @override
  String get emptyProductsBody =>
      'ستتوفر قائمة المنتجات (المنتجات، المتغيرات، الأسعار المتعددة، الرموز الشريطية) في المرحلة 3.';

  @override
  String get emptyInventoryTitle => 'لا توجد حركات مخزون';

  @override
  String get emptyInventoryBody =>
      'ستتوفر عمليات الإدخال والإخراج والتعديل في المرحلة 3، مع سجل كامل للحركات.';

  @override
  String get emptyMoreBody =>
      'سيتم تفعيل الوحدات التالية تدريجياً. لا يتم تقديم أي زر غير فعّال على أنه يعمل.';

  @override
  String get language => 'اللغة';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get settings => 'الإعدادات';

  @override
  String get settingsLanguageSubtitle => 'لغة الواجهة واتجاه العرض';

  @override
  String get version => 'الإصدار';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get errorTitle => 'حدث خطأ';

  @override
  String get startupErrorBody => 'تعذر تشغيل التطبيق بشكل صحيح.';

  @override
  String get databaseErrorBody => 'تعذر فتح قاعدة البيانات المحلية.';

  @override
  String get lockedFeature => 'غير متوفر';
}
