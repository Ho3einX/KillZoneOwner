/// Persian labels for API enum values and identifiers.
///
/// Unknown values fall back to the raw technical identifier, which is
/// acceptable UI per the localisation rules (technical identifiers only).
abstract final class Labels {
  static String _pick(Map<String, String> map, String? key) =>
      key == null ? '—' : (map[key] ?? key);

  static const _accountType = {
    'owner': 'مالک سامانه',
    'admin': 'مدیر',
    'user': 'کاربر',
  };
  static String accountType(String? v) => _pick(_accountType, v);

  static const _adminStatus = {'active': 'فعال', 'disabled': 'غیرفعال'};
  static String adminStatus(String? v) => _pick(_adminStatus, v);

  static const _userStatus = {
    'active': 'فعال',
    'temporarily_suspended': 'تعلیق موقت',
    'banned': 'مسدود',
    'restricted': 'محدودشده',
    'pending_review': 'در انتظار بررسی',
  };
  static String userStatus(String? v) => _pick(_userStatus, v);

  static const _roomStatus = {
    'draft': 'پیش‌نویس',
    'open': 'باز',
    'full': 'تکمیل ظرفیت',
    'locked': 'قفل‌شده',
    'live': 'در حال برگزاری',
    'completed': 'پایان‌یافته',
    'cancelled': 'لغوشده',
  };
  static String roomStatus(String? v) => _pick(_roomStatus, v);

  static const _severity = {
    'info': 'اطلاعاتی',
    'warning': 'هشدار',
    'critical': 'بحرانی',
  };
  static String severity(String? v) => _pick(_severity, v);

  static const _ipSource = {'manual': 'دستی', 'auto': 'خودکار'};
  static String ipSource(String? v) => _pick(_ipSource, v);

  static const _seasonStatus = {'active': 'فعال', 'archived': 'بایگانی‌شده'};
  static String seasonStatus(String? v) => _pick(_seasonStatus, v);

  static const _platform = {'android': 'اندروید', 'ios': 'iOS'};
  static String platform(String? v) => _pick(_platform, v);

  static const _pushReason = {
    'not_configured': 'Firebase پیکربندی نشده است.',
    'unreadable': 'فایل اعتبارنامه قابل خواندن نیست.',
    'inside_public_root': 'فایل اعتبارنامه نباید در پوشه عمومی وب باشد.',
    'invalid_json': 'فایل اعتبارنامه JSON معتبر نیست.',
    'token_request_failed': 'دریافت توکن دسترسی از Google ناموفق بود.',
  };
  static String pushReason(String? v) => _pick(_pushReason, v);

  // ── Modules (settings group `modules`) ────────────────────────────────────
  static const modules = {
    'rooms': 'اتاق‌ها و مسابقات',
    'teams': 'تیم‌ها',
    'deposits': 'واریز',
    'withdrawals': 'برداشت',
    'tickets': 'تیکت‌های پشتیبانی',
    'push': 'اعلان‌های پوش',
    'rankings': 'رتبه‌بندی',
    'seasons': 'فصل‌ها',
    'badges': 'نشان‌ها',
    'banners': 'بنرها',
    'announcements': 'اطلاعیه‌ها',
    'future_payment_gateway': 'درگاه پرداخت (آینده)',
  };
  static String module(String key) => modules[key] ?? key;

  // ── Permission catalog ────────────────────────────────────────────────────
  static const permissionModules = {
    'rooms': 'اتاق‌ها',
    'results': 'نتایج و تسویه',
    'finance': 'امور مالی',
    'tickets': 'پشتیبانی',
    'users': 'کاربران',
    'rankings': 'رتبه‌بندی',
    'badges': 'نشان‌ها',
    'content': 'محتوا',
    'audit': 'ممیزی و امنیت',
    'settings': 'تنظیمات',
    'admins': 'مدیران',
  };
  static String permissionModule(String key) => permissionModules[key] ?? key;

  static const permissions = {
    'rooms.view': 'مشاهده اتاق‌ها',
    'rooms.create': 'ایجاد اتاق',
    'rooms.update': 'ویرایش اتاق',
    'rooms.cancel': 'لغو اتاق',
    'rooms.start': 'شروع مسابقه',
    'rooms.manage_participants': 'مدیریت شرکت‌کنندگان',
    'results.enter': 'ثبت نتایج',
    'results.publish': 'انتشار نتایج',
    'results.correct': 'اصلاح نتایج',
    'settlements.finalize': 'نهایی‌سازی تسویه',
    'deposits.review': 'بررسی واریزها',
    'withdrawals.review': 'بررسی برداشت‌ها',
    'withdrawals.process': 'پردازش برداشت‌ها',
    'cards.review': 'بررسی کارت‌های بانکی',
    'wallet.adjust': 'اصلاح موجودی کیف پول',
    'finance.reports': 'گزارش‌های مالی',
    'tickets.view': 'مشاهده تیکت‌ها',
    'tickets.reply': 'پاسخ به تیکت‌ها',
    'tickets.close': 'بستن تیکت‌ها',
    'users.view': 'مشاهده کاربران',
    'users.restrict': 'اعمال محدودیت',
    'users.status': 'تغییر وضعیت کاربر',
    'scores.adjust': 'اصلاح امتیاز',
    'badges.manage': 'مدیریت نشان‌ها',
    'badges.grant': 'اعطای نشان',
    'banners.manage': 'مدیریت بنرها',
    'announcements.manage': 'مدیریت اطلاعیه‌ها',
    'audit.view': 'مشاهده گزارش ممیزی',
    'security.view': 'مشاهده رویدادهای امنیتی',
    'settings.manage': 'مدیریت تنظیمات',
    'app_releases.manage': 'مدیریت نسخه‌های اپلیکیشن',
    'admins.manage': 'مدیریت مدیران',
  };
  static String permission(String code) => permissions[code] ?? code;

  /// Persian names for the seeded built-in roles. Only applied while the role
  /// still has its seeded English name; renamed and custom roles keep theirs.
  static const builtinRoles = {
    'Support Admin': 'مدیر پشتیبانی',
    'Room Admin': 'مدیر اتاق‌ها',
    'Financial Admin': 'مدیر مالی',
    'User Management Admin': 'مدیر کاربران',
  };
  static String roleName(String name) => builtinRoles[name] ?? name;
}
