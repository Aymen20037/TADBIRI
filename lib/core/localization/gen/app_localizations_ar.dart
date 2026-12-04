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
      'ستظهر هنا المبيعات المؤكدة مع المدفوع والمبلغ المتبقي.';

  @override
  String get saleCancelled => 'ملغاة';

  @override
  String get saleCredit => 'بالدين';

  @override
  String get salePaid => 'مدفوعة';

  @override
  String get saleWalkInCustomer => 'زبون عابر';

  @override
  String get saleTotal => 'المجموع';

  @override
  String get saleDue => 'المتبقي';

  @override
  String get saleCollect => 'تحصيل';

  @override
  String get salePaymentSaved => 'تم تسجيل التحصيل';

  @override
  String get saleInvalidPayment => 'المبلغ المحصل غير صالح.';

  @override
  String get saleCancel => 'إلغاء البيع';

  @override
  String get saleCancelTitle => 'إلغاء عملية البيع';

  @override
  String get saleCancelReason => 'السبب إجباري';

  @override
  String get saleCancelledSaved => 'تم إلغاء البيع وتعويض المخزون والمدفوعات';

  @override
  String get posTitle => 'نقطة البيع';

  @override
  String get posNewSale => 'بيع جديد';

  @override
  String get posCart => 'السلة';

  @override
  String get posAddProduct => 'إضافة';

  @override
  String get posEmptyCart => 'السلة فارغة. أضف منتجاً للبدء.';

  @override
  String get posCustomer => 'الزبون';

  @override
  String get posPriceTier => 'التسعيرة';

  @override
  String get priceTierRetail => 'التقسيط';

  @override
  String get priceTierSemiWholesale => 'نصف الجملة';

  @override
  String get priceTierWholesale => 'الجملة';

  @override
  String get priceTierCarton => 'الكرتون';

  @override
  String get posQuantity => 'الكمية';

  @override
  String get posRemove => 'إزالة';

  @override
  String get posDiscountPercent => 'التخفيض العام';

  @override
  String get posDiscount => 'التخفيض';

  @override
  String get posPaymentMethod => 'طريقة الدفع';

  @override
  String get posPaidAmount => 'المبلغ المدفوع';

  @override
  String get posCreditHint =>
      'اتركه فارغاً للبيع بالدين. يجب حينها اختيار زبون.';

  @override
  String get posPayFull => 'دفع المجموع';

  @override
  String get posValidate => 'تأكيد البيع';

  @override
  String get posSelectProduct => 'اختيار منتج';

  @override
  String get posNoProducts => 'لا يوجد منتج متاح';

  @override
  String get posNoPaymentMethods =>
      'لا توجد طريقة دفع مفعلة. تحقق من البيانات المرجعية.';

  @override
  String get posWholeQuantityRequired => 'هذه الوحدة تقبل الكميات الصحيحة فقط.';

  @override
  String posSaved(String number) {
    return 'تم تسجيل البيع $number';
  }

  @override
  String get customerNew => 'عميل جديد';

  @override
  String get customerEdit => 'تعديل العميل';

  @override
  String get customerEmpty => 'لا يوجد عملاء';

  @override
  String get customerEmptyBody => 'أضف عميلاً لتتبع المبيعات بالدين ورصيده.';

  @override
  String get customerNoPhone => 'لا يوجد هاتف';

  @override
  String get customerCreditLimit => 'حد الائتمان';

  @override
  String get supplierNew => 'مورد جديد';

  @override
  String get supplierEdit => 'تعديل المورد';

  @override
  String get supplierEmpty => 'لا يوجد موردون';

  @override
  String get supplierEmptyBody => 'أضف مورداً لتتبع المشتريات والتسديدات.';

  @override
  String get supplierCompany => 'الشركة';

  @override
  String get partyName => 'الاسم';

  @override
  String get partyPhone => 'الهاتف';

  @override
  String get partyCity => 'المدينة';

  @override
  String get partyBalance => 'الرصيد';

  @override
  String get partyHistory => 'سجل العمليات';

  @override
  String get partyNoHistory => 'لا توجد عمليات مسجلة';

  @override
  String get purchaseNew => 'شراء جديد';

  @override
  String get purchaseEmpty => 'لا توجد مشتريات';

  @override
  String get purchaseEmptyBody => 'ستظهر هنا طلبات واستلامات الموردين.';

  @override
  String get purchaseNoSupplier => 'بدون مورد';

  @override
  String get purchaseAddProduct => 'إضافة منتج';

  @override
  String get purchaseUnitCost => 'تكلفة الوحدة';

  @override
  String get purchaseReceive => 'استلام الباقي';

  @override
  String get purchaseReceived => 'تم استلام السلع وتحديث المخزون';

  @override
  String get purchasePay => 'تسديد';

  @override
  String get purchaseOrdered => 'مطلوب';

  @override
  String get purchasePartial => 'مستلم جزئياً';

  @override
  String get purchaseReceivedStatus => 'مستلم';

  @override
  String get purchaseCancelTitle => 'إلغاء الشراء';

  @override
  String get purchaseCancelReason => 'السبب إجباري';

  @override
  String get purchaseInvalidLine => 'تحقق من المنتج والكمية والتكلفة.';

  @override
  String get purchaseInvalidPayment => 'مبلغ التسديد غير صالح.';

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
  String get dashboardSales => 'النشاط التجاري';

  @override
  String get dashboardTurnover => 'رقم المعاملات';

  @override
  String get dashboardCollected => 'المحصّل الصافي';

  @override
  String get dashboardReceivables => 'ديون العملاء';

  @override
  String get dashboardGrossMargin => 'الهامش الإجمالي';

  @override
  String get dashboardSupplierDebt => 'ديون الموردين';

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
  String get licenseUpdatesUntil => 'التحديثات حتى';

  @override
  String get licenseUpdatesExpired =>
      'انتهت التحديثات (يستمر التطبيق في العمل)';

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
  String get licenseImportFile => 'استيراد ملف .tdbl';

  @override
  String get licenseFileEmpty => 'الملف المحدد فارغ';

  @override
  String get licenseFileUnsupported => 'هذا الملف ليس ملف ترخيص .tdbl';

  @override
  String get licenseProductMismatch => 'هذه الرخصة مخصصة لمنتج آخر';

  @override
  String get licenseQrTitle => 'رمز QR الخاص بالتثبيت';

  @override
  String get licenseQrHint =>
      'اعرض رمز QR هذا على مُصدر الرخصة: فهو يحتوي على معرّف التثبيت الخاص بك.';

  @override
  String get licenseQrSave => 'حفظ رمز QR';

  @override
  String get licenseQrSaved => 'تم حفظ رمز QR';

  @override
  String get licenseQrSaveFailed => 'تعذّر حفظ رمز QR';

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
  String get productNew => 'منتج جديد';

  @override
  String get productEdit => 'تعديل المنتج';

  @override
  String get productName => 'اسم المنتج';

  @override
  String get productNameAr => 'الاسم بالعربية (اختياري)';

  @override
  String get productCategory => 'الفئة';

  @override
  String get productUnit => 'وحدة البيع';

  @override
  String get productBarcode => 'الرمز الشريطي';

  @override
  String get productScan => 'مسح';

  @override
  String get productCarton => 'الكرتون';

  @override
  String get productUnitsPerCarton => 'الوحدات في الكرتون';

  @override
  String get productCartonBarcode => 'رمز الكرتون الشريطي';

  @override
  String get productPrices => 'الأسعار';

  @override
  String get productPriceRetail => 'سعر التقسيط';

  @override
  String get productPriceSemi => 'سعر نصف الجملة';

  @override
  String get productPriceWholesale => 'سعر الجملة';

  @override
  String get productPriceCarton => 'سعر الكرتون';

  @override
  String get productCost => 'التكلفة المتوسطة';

  @override
  String get productMinStock => 'حد التنبيه';

  @override
  String get productTrackStock => 'تتبع المخزون';

  @override
  String get productImage => 'الصورة';

  @override
  String get productAddImage => 'إضافة صورة';

  @override
  String get productRemoveImage => 'إزالة الصورة';

  @override
  String get productOpeningStock => 'المخزون الأولي';

  @override
  String get productOpeningCost => 'تكلفة الشراء الأولية';

  @override
  String get productSave => 'حفظ المنتج';

  @override
  String get productCreated => 'تم حفظ المنتج';

  @override
  String get productUpdated => 'تم تحديث المنتج';

  @override
  String get productArchived => 'تمت أرشفة المنتج';

  @override
  String get productArchive => 'أرشفة';

  @override
  String get productArchiveConfirm =>
      'أرشفة هذا المنتج؟ سيختفي من القوائم، لكن سجل المخزون والمبيعات سيبقى محفوظاً.';

  @override
  String get productSearchHint => 'الاسم أو الرمز الشريطي أو المرجع';

  @override
  String get productFilterAll => 'الكل';

  @override
  String get productFilterLow => 'مخزون منخفض';

  @override
  String get productFilterOut => 'نفد';

  @override
  String get productStandardVariant => 'عادي';

  @override
  String get productVariants => 'المتغيرات';

  @override
  String get productVariantAdd => 'إضافة متغير';

  @override
  String get productVariantSize => 'المقاس';

  @override
  String get productVariantColor => 'اللون';

  @override
  String get productVariantLabel => 'التسمية';

  @override
  String get productVariantBarcode => 'الرمز الشريطي';

  @override
  String get productVariantStock => 'المخزون';

  @override
  String get productDetailStock => 'المخزون';

  @override
  String get productDetailHistory => 'سجل الحركات';

  @override
  String get productDetailPrices => 'الأسعار';

  @override
  String get productDetailInfo => 'معلومات';

  @override
  String get productDetailAdjust => 'تعديل المخزون';

  @override
  String get productNoHistory => 'لا توجد حركات مسجلة';

  @override
  String get productNoResults => 'لا يوجد منتج يطابق البحث';

  @override
  String get productStockOf => 'المخزون';

  @override
  String get productAddFirst => 'إضافة منتج';

  @override
  String get stockAlerts => 'تنبيهات المخزون';

  @override
  String get stockNoAlerts => 'لا توجد تنبيهات: جميع المنتجات فوق حد التنبيه.';

  @override
  String get stockRecent => 'آخر الحركات';

  @override
  String get stockEntry => 'إدخال مخزون';

  @override
  String get stockExit => 'إخراج مخزون';

  @override
  String get stockAdjust => 'تعديل';

  @override
  String get stockQuantity => 'الكمية';

  @override
  String get stockReason => 'السبب';

  @override
  String get stockNote => 'ملاحظة (اختياري)';

  @override
  String get stockSaveMovement => 'حفظ';

  @override
  String get stockMovementSaved => 'تم تسجيل الحركة';

  @override
  String get stockInsufficient => 'المخزون غير كافٍ';

  @override
  String get stockNoMovements => 'لا توجد حركات مخزون';

  @override
  String get stockInventory => 'الجرد';

  @override
  String get stockImport => 'استيراد منتجات';

  @override
  String get stockAdjustTitle => 'حركة مخزون';

  @override
  String get stockCurrent => 'المخزون الحالي';

  @override
  String get stockNewValue => 'المخزون الجديد';

  @override
  String get stockTypeOpening => 'المخزون الأولي';

  @override
  String get stockTypePurchaseIn => 'إدخال (شراء)';

  @override
  String get stockTypeSaleOut => 'إخراج (بيع)';

  @override
  String get stockTypeAdjustmentIn => 'تعديل (+)';

  @override
  String get stockTypeAdjustmentOut => 'تعديل (−)';

  @override
  String get stockTypeDamageOut => 'تلف / خسارة';

  @override
  String get stockTypeInventoryGain => 'فائض الجرد';

  @override
  String get stockTypeInventoryLoss => 'عجز الجرد';

  @override
  String get inventoryTitle => 'الجرد';

  @override
  String get inventoryStart => 'بدء جرد';

  @override
  String get inventoryInProgress => 'جرد جارٍ';

  @override
  String get inventoryCounted => 'المحسوب';

  @override
  String get inventoryTheoretical => 'النظري';

  @override
  String get inventoryDifference => 'الفرق';

  @override
  String get inventoryClose => 'إغلاق الجرد';

  @override
  String get inventoryCancel => 'إلغاء الجرد';

  @override
  String get inventoryClosed => 'تم إغلاق الجرد';

  @override
  String get inventoryEmpty => 'لا توجد منتجات للجرد';

  @override
  String get inventoryConfirm => 'سيتم تسجيل الفروق كحركات مخزون. المتابعة؟';

  @override
  String get inventoryStartConfirm =>
      'الجرد يثبّت المخزون النظري الحالي. هل تريد البدء؟';

  @override
  String inventoryProgress(int counted, int total) {
    return '$counted / $total محسوب';
  }

  @override
  String get categoriesTitle => 'الفئات';

  @override
  String get categoryNew => 'فئة جديدة';

  @override
  String get categoryName => 'اسم الفئة';

  @override
  String get categoryNameAr => 'الاسم بالعربية (اختياري)';

  @override
  String get categoryArchived => 'تمت أرشفة الفئة';

  @override
  String get categoryArchive => 'أرشفة';

  @override
  String categoryCount(int count) {
    return '$count منتج';
  }

  @override
  String get importTitle => 'استيراد منتجات';

  @override
  String get importPickFile => 'اختيار ملف CSV';

  @override
  String get importColumns =>
      'الأعمدة المتوقعة: nom, unite, prix_detail, prix_gros, code_barres, stock, seuil. يمكن أن يحتوي السطر الأول على العناوين.';

  @override
  String get importPreview => 'معاينة';

  @override
  String get importApply => 'استيراد';

  @override
  String importDone(int imported, int skipped) {
    return 'تم استيراد $imported منتج، وتجاهل $skipped سطر';
  }

  @override
  String get importEmpty => 'لا يوجد سطر صالح في هذا الملف';

  @override
  String get importInvalidQuantity => 'كمية غير صالحة';

  @override
  String get importInvalidPrice => 'سعر غير صالح';

  @override
  String get scanTitle => 'مسح رمز شريطي';

  @override
  String get scanHint => 'ضع الرمز الشريطي داخل الإطار';

  @override
  String get scanPermission => 'تعذر الوصول إلى الكاميرا. أدخل الرمز يدوياً.';

  @override
  String get scanSearching => 'جارٍ البحث…';

  @override
  String get scanNotFound => 'لا يوجد منتج بهذا الرمز';

  @override
  String get search => 'بحث';

  @override
  String get lockedFeature => 'غير متوفر';

  @override
  String get cashOpen => 'فتح الصندوق';

  @override
  String get cashClose => 'إغلاق الصندوق';

  @override
  String get cashClosed => 'الصندوق مغلق';

  @override
  String get cashNoSession => 'لا توجد جلسة صندوق مفتوحة';

  @override
  String get cashNoSessionBody => 'افتح جلسة لتسجيل الحركات النقدية.';

  @override
  String get cashOpeningFund => 'رصيد الافتتاح';

  @override
  String get cashExpected => 'الرصيد النظري';

  @override
  String get cashCounted => 'المبلغ المحسوب';

  @override
  String get cashDifference => 'الفرق';

  @override
  String get cashDeposit => 'إدخال يدوي';

  @override
  String get cashWithdrawal => 'إخراج يدوي';

  @override
  String get cashMovement => 'حركة الصندوق';

  @override
  String get cashHistory => 'سجل الجلسات';

  @override
  String get expenseNew => 'مصروف جديد';

  @override
  String get expenseEmpty => 'لا توجد مصاريف';

  @override
  String get expenseEmptyBody => 'ستظهر المصاريف المسجلة هنا.';

  @override
  String get expenseCategory => 'الفئة';

  @override
  String get expenseMethod => 'طريقة الدفع';

  @override
  String get expenseDescription => 'الوصف';

  @override
  String get financeAmount => 'المبلغ';

  @override
  String get financeNote => 'ملاحظة (اختياري)';

  @override
  String get financeSave => 'حفظ';

  @override
  String get financeReports => 'التقارير المالية';

  @override
  String get financeSales => 'المبيعات';

  @override
  String get financePurchases => 'المشتريات المستلمة';

  @override
  String get financeExpenses => 'المصاريف';

  @override
  String get financeGrossProfit => 'هامش الربح الإجمالي';

  @override
  String get financeNetResult => 'النتيجة بعد المصاريف';

  @override
  String get financeReceivables => 'ديون الزبائن';

  @override
  String get financePayables => 'ديون الموردين';

  @override
  String get documentsTitle => 'الوثائق التجارية';

  @override
  String get documentsEmpty => 'لا توجد وثائق';

  @override
  String get documentsEmptyBody =>
      'أنشئ فاتورة أو عرض سعر أو وصلاً انطلاقاً من البيانات الحقيقية.';

  @override
  String get documentNew => 'وثيقة جديدة';

  @override
  String get documentType => 'نوع الوثيقة';

  @override
  String get documentInvoice => 'فاتورة';

  @override
  String get documentQuote => 'عرض سعر';

  @override
  String get documentPurchaseOrder => 'طلب شراء';

  @override
  String get documentDeliveryNote => 'وصل تسليم';

  @override
  String get documentReceipt => 'وصل أداء';

  @override
  String get documentNoParty => 'الطرف غير محدد';

  @override
  String get documentDescription => 'البيان';

  @override
  String get documentQuantity => 'الكمية';

  @override
  String get documentUnitPrice => 'سعر الوحدة';

  @override
  String get documentPreview => 'معاينة الوثيقة';

  @override
  String get documentNotFound => 'الوثيقة غير موجودة';

  @override
  String get reportTopProducts => 'المنتجات الأكثر مبيعاً';

  @override
  String get reportFlopProducts => 'المنتجات الأقل مبيعاً';

  @override
  String get reportQuantity => 'الكمية المباعة';

  @override
  String get reportRevenue => 'رقم المعاملات';

  @override
  String get reportMargin => 'الهامش';

  @override
  String get reportFromDate => 'من';

  @override
  String get reportToDate => 'إلى';

  @override
  String get reportAllCategories => 'كل الفئات';

  @override
  String get reportExportXlsx => 'تصدير XLSX';

  @override
  String get reportExported => 'تم حفظ ملف XLSX';

  @override
  String get securityUsers => 'المستخدمون والصلاحيات';

  @override
  String get securityUsersSubtitle => 'الحسابات المحلية والأدوار والصلاحيات';

  @override
  String get securityUser => 'المستخدم';

  @override
  String get securityUserNew => 'مستخدم جديد';

  @override
  String get securityUserEdit => 'تعديل المستخدم';

  @override
  String get securityUserName => 'الاسم الكامل';

  @override
  String get securityUsername => 'اسم الدخول (اختياري)';

  @override
  String get securityUserPin => 'الرمز السري';

  @override
  String get securityUserNewPin => 'رمز سري جديد (اختياري)';

  @override
  String get securityRole => 'الدور';

  @override
  String get securityUserActive => 'الحساب نشط';

  @override
  String get securityUserInvalid =>
      'تحقق من الاسم والرمز السري (من 4 إلى 6 أرقام).';

  @override
  String get securityUserSaved => 'تم حفظ المستخدم';

  @override
  String get securityRoleAdmin => 'مدير النظام';

  @override
  String get securityRoleManager => 'المسير';

  @override
  String get securityRoleCashier => 'أمين الصندوق';

  @override
  String get securityRoleEmployee => 'موظف';

  @override
  String get securityAudit => 'سجل التدقيق';

  @override
  String get securityAuditSubtitle => 'سجل العمليات الحساسة';

  @override
  String get securityAuditSearch => 'البحث عن عملية أو مستخدم أو عنصر';

  @override
  String get securitySystem => 'النظام';

  @override
  String get securityBefore => 'قبل';

  @override
  String get securityAfter => 'بعد';

  @override
  String get backupTitle => 'النسخ الاحتياطي والاستعادة';

  @override
  String get backupSubtitle => 'أرشيف موثوق لجميع البيانات';

  @override
  String get backupDescription =>
      'أنشئ أرشيفاً كاملاً مع بيان وتحقق SHA-256. يتم التحقق من سلامة الاستعادة وإنشاء نسخة أمان تلقائياً.';

  @override
  String get backupCreate => 'إنشاء نسخة احتياطية';

  @override
  String get backupCreated => 'تم حفظ النسخة الاحتياطية';

  @override
  String get backupRestore => 'استعادة';

  @override
  String backupConfirm(String date) {
    return 'هل تريد استعادة نسخة $date؟ سيتم استبدال البيانات الحالية بعد إنشاء نسخة أمان.';
  }

  @override
  String get backupRestored => 'اكتملت الاستعادة';

  @override
  String get backupRestartRequired =>
      'يجب إعادة تشغيل تدبيري لفتح قاعدة البيانات المستعادة.';

  @override
  String get backupSafetyCopy => 'نسخة الأمان';

  @override
  String get backupRestart => 'إغلاق وإعادة التشغيل';

  @override
  String get licenseInstallationId => 'معرّف التثبيت';

  @override
  String get licenseCopyInstallationId => 'نسخ المعرّف';

  @override
  String get licenseInstallationCopied => 'تم نسخ المعرّف';

  @override
  String get licenseRecoveryHelp =>
      'عند تغيير الجهاز، أرسل المعرّف الجديد إلى مُصدر الترخيص للحصول على رمز بديل موقّع.';
}
