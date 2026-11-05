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
  String get commonContinue => 'متابعة';

  @override
  String get commonBack => 'رجوع';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonNext => 'التالي';

  @override
  String get commonFinish => 'إنهاء';

  @override
  String get commonRequired => 'هذا الحقل مطلوب';

  @override
  String get commonOptional => 'اختياري';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonClose => 'إغلاق';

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
  String get dashboardCatalog => 'الكتالوج';

  @override
  String get dashboardProducts => 'المنتجات';

  @override
  String get dashboardStockValue => 'قيمة المخزون';

  @override
  String get dashboardOutOfStock => 'نفد المخزون';

  @override
  String get dashboardLowStock => 'مخزون منخفض';

  @override
  String get dashboardSalesPending =>
      'ستُفعّل مؤشرات المبيعات والأرباح والديون في المرحلة 4، عندما تصبح المبيعات حقيقية.';

  @override
  String get dashboardNoProducts => 'لا توجد منتجات مسجلة حالياً.';

  @override
  String get onboardingWelcomeTitle => 'مرحباً بك في تدبيري';

  @override
  String get onboardingWelcomeBody =>
      'لنُعدّ متجرك في بضع خطوات. تبقى كل البيانات على هاتفك: لا حاجة لاتصال بالإنترنت.';

  @override
  String get onboardingStepLanguage => 'اللغة';

  @override
  String get onboardingStepShop => 'المتجر';

  @override
  String get onboardingStepPin => 'الأمان';

  @override
  String get onboardingStepLicense => 'الرخصة';

  @override
  String get onboardingShopName => 'اسم المتجر';

  @override
  String get onboardingPhone => 'الهاتف';

  @override
  String get onboardingCity => 'المدينة';

  @override
  String get onboardingAddress => 'العنوان';

  @override
  String get onboardingIce => 'ICE';

  @override
  String get onboardingRc => 'السجل التجاري';

  @override
  String get onboardingIf => 'المعرّف الضريبي';

  @override
  String get onboardingPatente => 'الضريبة المهنية';

  @override
  String get onboardingFiscalHint =>
      'اختياري — ستظهر هذه المعلومات على وثائقك التجارية.';

  @override
  String get onboardingPinTitle => 'أنشئ رمزك السري';

  @override
  String get onboardingPinBody =>
      'يحمي هذا الرمز الوصول إلى متجرك. من 4 إلى 6 أرقام.';

  @override
  String get onboardingPinConfirm => 'أكّد الرمز السري';

  @override
  String get onboardingPinMismatch => 'الرمزان غير متطابقين';

  @override
  String get onboardingPinLength => 'يجب أن يتكون الرمز من 4 إلى 6 أرقام';

  @override
  String get onboardingShopSaved => 'تم حفظ المتجر';

  @override
  String get pinEnterTitle => 'أدخل رمزك السري';

  @override
  String get pinWrong => 'رمز غير صحيح';

  @override
  String pinAttemptsLeft(int count) {
    return 'بقيت $count محاولة';
  }

  @override
  String pinLockedFor(int seconds) {
    return 'محاولات كثيرة. أعد المحاولة بعد $seconds ثانية.';
  }

  @override
  String get pinUnlock => 'إلغاء القفل';

  @override
  String get lockSubtitle => 'التطبيق مقفل';

  @override
  String get licenseTitle => 'تفعيل الرخصة';

  @override
  String get licenseBody =>
      'الصق المفتاح الذي تلقيته عند الشراء. يتم التحقق على هاتفك دون اتصال بالإنترنت.';

  @override
  String get licenseField => 'مفتاح الرخصة';

  @override
  String get licenseActivate => 'تفعيل';

  @override
  String get licenseInvalid => 'هذا المفتاح غير صالح';

  @override
  String get licenseExpired => 'انتهت صلاحية هذه الرخصة';

  @override
  String get licenseDeviceMismatch => 'هذه الرخصة مرتبطة بجهاز آخر';

  @override
  String get licenseBadSignature => 'توقيع الرخصة غير صالح';

  @override
  String get licenseUnsupported => 'نسخة الرخصة غير مدعومة';

  @override
  String get licenseActive => 'الرخصة سارية';

  @override
  String get licenseEdition => 'الإصدار';

  @override
  String get licenseProductVersion => 'النسخة المشتراة';

  @override
  String get licenseExpires => 'تنتهي في';

  @override
  String get licensePerpetual => 'رخصة دائمة';

  @override
  String get licenseActivatedAt => 'تم التفعيل في';

  @override
  String get licenseInstallation => 'معرّف التثبيت';

  @override
  String get licenseChange => 'تفعيل مفتاح آخر';

  @override
  String get licenseNoKey => 'ليس لدي مفتاح بعد';

  @override
  String get licenseNoKeyBody =>
      'اتصل بناشر تدبيري للحصول على رخصة. لا يمكن استخدام التطبيق دون رخصة صالحة.';

  @override
  String get licenseRequired => 'الرخصة مطلوبة';

  @override
  String get licenseActivationSuccess => 'تم تفعيل الرخصة';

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
  String get settingsShop => 'معلومات المتجر';

  @override
  String get settingsShopSubtitle => 'الاسم والعنوان ومعلومات الاتصال والضرائب';

  @override
  String get settingsSecurity => 'الأمان';

  @override
  String get settingsSecuritySubtitle => 'الرمز السري والقفل';

  @override
  String get settingsLicense => 'الرخصة';

  @override
  String get settingsLicenseSubtitle => 'حالة الرخصة والتفعيل';

  @override
  String get settingsAbout => 'حول التطبيق';

  @override
  String get settingsAboutSubtitle => 'الإصدار والمعلومات القانونية';

  @override
  String get settingsLockNow => 'اقفل الآن';

  @override
  String get shopSaved => 'تم حفظ المعلومات';

  @override
  String get securityChangePin => 'تغيير الرمز السري';

  @override
  String get securityCurrentPin => 'الرمز السري الحالي';

  @override
  String get securityNewPin => 'الرمز السري الجديد';

  @override
  String get pinChanged => 'تم تغيير الرمز السري';

  @override
  String get aboutOffline => 'يعمل بالكامل دون اتصال';

  @override
  String get aboutFonts => 'الخطوط: Inter و Noto Sans Arabic (رخصة OFL)';

  @override
  String get aboutLicence => 'رخصة الاستخدام';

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
