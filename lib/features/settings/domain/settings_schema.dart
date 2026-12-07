import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_theme.dart';

/// How a settings value is edited.
enum FieldKind {
  boolean,
  integer,
  text,
  nullableText,
  nullableInt,
  secret,
  choice,
  intPair,
  stringList,
  choiceList,
  boolMap,
  capacityLimits,
  refundPolicy,
  destinationCards,

  /// Fallback for keys the app does not know: raw JSON editor.
  json,
}

/// Editor description for one key of a settings group.
///
/// The kinds mirror the backend's allow-listed validation
/// (`app/Modules/Owner/SettingsValidator.php`): bools must stay bools, ints
/// must be non-negative ints, arrays stay arrays, nullable strings accept null.
class FieldSpec {
  const FieldSpec(
    this.key,
    this.label,
    this.kind, {
    this.help,
    this.unit,
    this.min,
    this.max,
    this.options = const {},
    this.ltr = false,
    this.itemPattern,
  });

  final String key;
  final String label;
  final FieldKind kind;
  final String? help;
  final String? unit;
  final int? min;
  final int? max;

  /// value → Persian label (choice / choiceList / boolMap / capacityLimits).
  final Map<String?, String> options;

  /// Left-to-right input (hosts, emails, paths, identifiers).
  final bool ltr;

  /// Validation pattern for each element of a string list.
  final RegExp? itemPattern;
}

/// Presentation metadata of a settings group.
class GroupSpec {
  const GroupSpec(
    this.key,
    this.title,
    this.icon,
    this.color, {
    this.description,
    this.fields = const [],
  });

  final String key;
  final String title;
  final IconData icon;
  final Color color;
  final String? description;
  final List<FieldSpec> fields;

  FieldSpec? field(String key) {
    for (final f in fields) {
      if (f.key == key) return f;
    }
    return null;
  }
}

const _sec = 'ثانیه';
const _min = 'دقیقه';
const _hour = 'ساعت';
const _day = 'روز';
const _toman = 'تومان';
const _bps = 'واحد پایه (۱۰۰ = ۱٪)';

final _hostRe = RegExp(r'^[a-z0-9.-]+\.[a-z]{2,}$', caseSensitive: false);
final _avatarRe = RegExp(r'^[a-z0-9_]{2,64}$');

/// All groups documented by `GET /owner/settings` (defaults.php order).
/// The `modules` group is edited on its own screen (`/owner/modules`).
final settingsSchema = <GroupSpec>[
  GroupSpec(
    'app',
    'اطلاعات برنامه',
    FLucideIcons.layoutGrid,
    AppColors.blue,
    description: 'نام، ایمیل پشتیبانی و منطقه زمانی نمایش.',
    fields: [
      const FieldSpec('name', 'نام برنامه', FieldKind.text),
      const FieldSpec(
        'logo_file_id',
        'شناسه فایل لوگو',
        FieldKind.nullableText,
        help: 'شناسه فایل بارگذاری‌شده؛ خالی یعنی بدون لوگو.',
        ltr: true,
      ),
      const FieldSpec(
        'support_email',
        'ایمیل پشتیبانی',
        FieldKind.text,
        ltr: true,
      ),
      const FieldSpec(
        'display_timezone',
        'منطقه زمانی نمایش',
        FieldKind.text,
        help: 'شناسه استاندارد IANA، مثلاً Asia/Tehran.',
        ltr: true,
      ),
      const FieldSpec('currency', 'واحد پول', FieldKind.text, ltr: true),
      const FieldSpec('about', 'درباره ما', FieldKind.text),
    ],
  ),
  GroupSpec(
    'maintenance',
    'حالت تعمیر و نگهداری',
    FLucideIcons.server,
    AppColors.orange,
    description: 'در این حالت، بخش‌های کاربران موقتاً در دسترس نیستند.',
    fields: [
      const FieldSpec('enabled', 'فعال‌سازی حالت تعمیر', FieldKind.boolean),
    ],
  ),
  GroupSpec(
    'otp',
    'کد تأیید یک‌بارمصرف',
    FLucideIcons.keyRound,
    AppColors.purple,
    description: 'اعتبار، محدودیت‌ها و فاصله ارسال کدهای ورود کاربران.',
    fields: [
      const FieldSpec(
        'ttl_seconds',
        'مدت اعتبار کد',
        FieldKind.integer,
        unit: _sec,
        min: 60,
        max: 900,
      ),
      const FieldSpec(
        'max_attempts',
        'حداکثر تلاش ناموفق',
        FieldKind.integer,
        min: 1,
        max: 10,
      ),
      const FieldSpec(
        'per_email_per_hour',
        'سقف ارسال برای هر ایمیل در ساعت',
        FieldKind.integer,
      ),
      const FieldSpec(
        'per_ip_per_hour',
        'سقف ارسال برای هر IP در ساعت',
        FieldKind.integer,
      ),
      const FieldSpec(
        'global_per_hour',
        'سقف کل ارسال در ساعت',
        FieldKind.integer,
      ),
      const FieldSpec(
        'cooldown_seconds',
        'فاصله اولیه ارسال مجدد',
        FieldKind.integer,
        unit: _sec,
      ),
      const FieldSpec(
        'cooldown_multiplier',
        'ضریب افزایش فاصله',
        FieldKind.integer,
      ),
      const FieldSpec(
        'max_cooldown_seconds',
        'حداکثر فاصله ارسال مجدد',
        FieldKind.integer,
        unit: _sec,
      ),
      const FieldSpec(
        'verify_per_ip_per_minute',
        'سقف تأیید کد برای هر IP در دقیقه',
        FieldKind.integer,
      ),
    ],
  ),
  GroupSpec(
    'auth',
    'احراز هویت',
    FLucideIcons.lock,
    AppColors.blue,
    description: 'طول عمر توکن‌های دسترسی، تمدید و ثبت‌نام.',
    fields: [
      const FieldSpec(
        'access_ttl_seconds',
        'اعتبار توکن دسترسی',
        FieldKind.integer,
        unit: _sec,
        min: 60,
        max: 3600,
      ),
      const FieldSpec(
        'refresh_ttl_days',
        'اعتبار توکن تمدید',
        FieldKind.integer,
        unit: _day,
      ),
      const FieldSpec(
        'registration_token_ttl_seconds',
        'اعتبار توکن ثبت‌نام',
        FieldKind.integer,
        unit: _sec,
      ),
    ],
  ),
  GroupSpec(
    'sessions',
    'نشست‌های کاربران',
    FLucideIcons.monitorSmartphone,
    AppColors.teal,
    fields: [
      const FieldSpec(
        'min_age_days_to_revoke_others',
        'حداقل عمر نشست برای بستن نشست‌های دیگر',
        FieldKind.integer,
        unit: _day,
      ),
    ],
  ),
  GroupSpec(
    'admin_security',
    'امنیت ورود کارکنان',
    FLucideIcons.shieldCheck,
    AppColors.green,
    description: 'قفل موقت پس از تلاش‌های ناموفق و تغییر رمز توسط مدیران.',
    fields: [
      const FieldSpec('max_failures', 'حداکثر تلاش ناموفق', FieldKind.integer),
      const FieldSpec(
        'failure_window_seconds',
        'بازه شمارش تلاش‌ها',
        FieldKind.integer,
        unit: _sec,
      ),
      const FieldSpec(
        'lockout_base_seconds',
        'مدت پایه قفل',
        FieldKind.integer,
        unit: _sec,
      ),
      const FieldSpec(
        'lockout_max_seconds',
        'حداکثر مدت قفل',
        FieldKind.integer,
        unit: _sec,
      ),
      const FieldSpec(
        'allow_self_password_change',
        'اجازه تغییر رمز توسط خود مدیران',
        FieldKind.boolean,
      ),
    ],
  ),
  GroupSpec(
    'ip_protection',
    'محافظت خودکار IP',
    FLucideIcons.shieldBan,
    AppColors.red,
    description: 'مسدودسازی خودکار نشانی‌های مشکوک.',
    fields: [
      const FieldSpec(
        'auto_block_enabled',
        'مسدودسازی خودکار',
        FieldKind.boolean,
      ),
      const FieldSpec('failure_threshold', 'آستانه خطا', FieldKind.integer),
      const FieldSpec(
        'distinct_identifier_threshold',
        'آستانه شناسه‌های متفاوت',
        FieldKind.integer,
      ),
      const FieldSpec(
        'window_seconds',
        'بازه بررسی',
        FieldKind.integer,
        unit: _sec,
      ),
      const FieldSpec(
        'block_minutes',
        'مدت مسدودسازی',
        FieldKind.integer,
        unit: _min,
      ),
      const FieldSpec(
        'max_block_minutes',
        'حداکثر مدت مسدودسازی',
        FieldKind.integer,
        unit: _min,
      ),
    ],
  ),
  GroupSpec(
    'rate_limits',
    'محدودیت نرخ درخواست',
    FLucideIcons.gauge,
    AppColors.orange,
    description: 'برای هر گروه: حداکثر تعداد درخواست در یک بازه زمانی.',
    fields: [
      const FieldSpec('public', 'عمومی', FieldKind.intPair),
      const FieldSpec('search', 'جست‌وجو', FieldKind.intPair),
      const FieldSpec('uploads', 'بارگذاری فایل', FieldKind.intPair),
      const FieldSpec('financial', 'عملیات مالی', FieldKind.intPair),
      const FieldSpec('refresh', 'تمدید توکن', FieldKind.intPair),
      const FieldSpec('otp_verify', 'تأیید کد یک‌بارمصرف', FieldKind.intPair),
      const FieldSpec('admin_login', 'ورود کارکنان', FieldKind.intPair),
      const FieldSpec('messages', 'ارسال پیام', FieldKind.intPair),
    ],
  ),
  GroupSpec(
    'wallet',
    'کیف پول و برداشت',
    FLucideIcons.wallet,
    AppColors.green,
    fields: [
      const FieldSpec(
        'min_withdraw_available_balance',
        'حداقل موجودی برای برداشت',
        FieldKind.integer,
        unit: _toman,
      ),
      const FieldSpec(
        'min_withdraw_amount_exclusive',
        'حداقل مبلغ برداشت',
        FieldKind.integer,
        unit: _toman,
        help: 'مبلغ درخواست باید بیشتر از این مقدار باشد.',
      ),
      const FieldSpec(
        'max_withdraw_amount',
        'حداکثر مبلغ برداشت',
        FieldKind.integer,
        unit: _toman,
      ),
      const FieldSpec(
        'destination_policy',
        'سیاست مقصد برداشت',
        FieldKind.choice,
        options: {
          'any_card': 'هر کارت بانکی',
          'registered_card_only': 'فقط کارت ثبت‌شده کاربر',
        },
      ),
      const FieldSpec(
        'card_change_requires_review',
        'تغییر کارت نیازمند بررسی',
        FieldKind.boolean,
      ),
    ],
  ),
  GroupSpec(
    'deposits',
    'واریز',
    FLucideIcons.wallet,
    AppColors.teal,
    fields: [
      const FieldSpec(
        'min_amount',
        'حداقل مبلغ واریز',
        FieldKind.integer,
        unit: _toman,
      ),
      const FieldSpec(
        'max_amount',
        'حداکثر مبلغ واریز',
        FieldKind.integer,
        unit: _toman,
      ),
      const FieldSpec(
        'max_pending_per_user',
        'حداکثر واریز در انتظار هر کاربر',
        FieldKind.integer,
      ),
      const FieldSpec(
        'destination_cards',
        'کارت‌های مقصد واریز',
        FieldKind.destinationCards,
      ),
    ],
  ),
  GroupSpec(
    'fees',
    'کارمزد پلتفرم',
    FLucideIcons.chartColumn,
    AppColors.purple,
    description: 'حداقل ≤ پیش‌فرض ≤ حداکثر ≤ ۱۰۰۰۰ واحد پایه.',
    fields: [
      const FieldSpec(
        'default_platform_fee_bps',
        'کارمزد پیش‌فرض',
        FieldKind.integer,
        unit: _bps,
        max: 10000,
      ),
      const FieldSpec(
        'min_platform_fee_bps',
        'حداقل کارمزد',
        FieldKind.integer,
        unit: _bps,
        max: 10000,
      ),
      const FieldSpec(
        'max_platform_fee_bps',
        'حداکثر کارمزد',
        FieldKind.integer,
        unit: _bps,
        max: 10000,
      ),
    ],
  ),
  GroupSpec(
    'rooms',
    'اتاق‌ها',
    FLucideIcons.layers,
    AppColors.blue,
    fields: [
      const FieldSpec(
        'capacity_limits',
        'محدوده ظرفیت',
        FieldKind.capacityLimits,
        options: {'battle_royale': 'بتل رویال', 'multiplayer': 'چندنفره'},
      ),
      const FieldSpec(
        'default_refund_policy',
        'سیاست بازپرداخت پیش‌فرض',
        FieldKind.refundPolicy,
      ),
      const FieldSpec(
        'leader_auto_accept',
        'پذیرش خودکار توسط سرگروه',
        FieldKind.boolean,
      ),
      FieldSpec(
        'release_code_on',
        'آزادسازی کد اتاق در وضعیت',
        FieldKind.choiceList,
        options: {
          for (final s in const [
            'open',
            'full',
            'locked',
            'live',
            'completed',
            'cancelled',
          ])
            s: Labels.roomStatus(s),
        },
      ),
    ],
  ),
  GroupSpec(
    'teams',
    'تیم‌ها',
    FLucideIcons.users,
    AppColors.green,
    fields: [
      const FieldSpec(
        'post_match_leave_policy',
        'خروج از تیم پس از مسابقه',
        FieldKind.choice,
        options: {
          'immediate': 'بلافاصله',
          'leader_approval': 'با تأیید سرگروه',
        },
      ),
      const FieldSpec(
        'max_active_teams_per_user',
        'حداکثر تیم فعال هر کاربر',
        FieldKind.integer,
      ),
    ],
  ),
  GroupSpec(
    'seasons',
    'فصل‌ها',
    FLucideIcons.calendar,
    AppColors.orange,
    fields: [
      const FieldSpec(
        'length_days',
        'طول فصل',
        FieldKind.integer,
        unit: _day,
        min: 1,
        max: 365,
      ),
      const FieldSpec('auto_rollover', 'تغییر خودکار فصل', FieldKind.boolean),
    ],
  ),
  GroupSpec(
    'rankings',
    'رتبه‌بندی',
    FLucideIcons.trophy,
    AppColors.orange,
    fields: [
      const FieldSpec(
        'default_leaderboard_size',
        'اندازه پیش‌فرض جدول رده‌بندی',
        FieldKind.integer,
      ),
      const FieldSpec(
        'top_players_on_home',
        'تعداد برترین‌ها در صفحه اصلی',
        FieldKind.integer,
      ),
    ],
  ),
  GroupSpec(
    'uploads',
    'بارگذاری فایل',
    FLucideIcons.layers,
    AppColors.teal,
    fields: [
      const FieldSpec(
        'max_kb',
        'حداکثر حجم فایل',
        FieldKind.integer,
        unit: 'کیلوبایت',
      ),
      const FieldSpec(
        'daily_quota',
        'سهمیه روزانه هر کاربر',
        FieldKind.integer,
      ),
      const FieldSpec(
        'link_ttl_seconds',
        'اعتبار پیوند دانلود',
        FieldKind.integer,
        unit: _sec,
      ),
    ],
  ),
  GroupSpec(
    'tickets',
    'تیکت‌ها',
    FLucideIcons.ticket,
    AppColors.blue,
    fields: [
      const FieldSpec(
        'max_attachments',
        'حداکثر پیوست هر پیام',
        FieldKind.integer,
      ),
      const FieldSpec(
        'max_message_length',
        'حداکثر طول پیام',
        FieldKind.integer,
        unit: 'نویسه',
      ),
    ],
  ),
  GroupSpec(
    'banners',
    'بنرها',
    FLucideIcons.layoutGrid,
    AppColors.purple,
    fields: [
      FieldSpec(
        'allowed_external_hosts',
        'دامنه‌های مجاز پیوند بیرونی',
        FieldKind.stringList,
        ltr: true,
        itemPattern: _hostRe,
      ),
      const FieldSpec(
        'internal_screens',
        'صفحه‌های داخلی مجاز',
        FieldKind.stringList,
        ltr: true,
      ),
    ],
  ),
  GroupSpec(
    'smtp',
    'ایمیل (SMTP)',
    FLucideIcons.mail,
    AppColors.blue,
    description: 'برای ارسال اطلاعات ورود مدیران و کدهای تأیید.',
    fields: [
      const FieldSpec('host', 'میزبان', FieldKind.nullableText, ltr: true),
      const FieldSpec(
        'port',
        'درگاه (Port)',
        FieldKind.nullableInt,
        min: 1,
        max: 65535,
      ),
      const FieldSpec(
        'encryption',
        'رمزنگاری',
        FieldKind.choice,
        options: {null: 'بدون رمزنگاری', 'tls': 'TLS', 'ssl': 'SSL'},
      ),
      const FieldSpec(
        'username',
        'نام کاربری',
        FieldKind.nullableText,
        ltr: true,
      ),
      const FieldSpec('password', 'رمز عبور', FieldKind.secret, ltr: true),
      const FieldSpec(
        'from_email',
        'ایمیل فرستنده',
        FieldKind.nullableText,
        ltr: true,
      ),
      const FieldSpec('from_name', 'نام فرستنده', FieldKind.nullableText),
    ],
  ),
  GroupSpec(
    'firebase',
    'اعلان‌ها (Firebase)',
    FLucideIcons.bell,
    AppColors.orange,
    fields: [
      const FieldSpec(
        'project_id',
        'شناسه پروژه',
        FieldKind.nullableText,
        ltr: true,
      ),
      const FieldSpec(
        'credentials_path',
        'مسیر فایل اعتبارنامه',
        FieldKind.nullableText,
        help: 'مسیر مطلق روی سرور، بیرون از پوشه عمومی وب.',
        ltr: true,
      ),
    ],
  ),
  GroupSpec(
    'avatars',
    'آواتارها',
    FLucideIcons.users,
    AppColors.teal,
    fields: [
      FieldSpec(
        'allowed',
        'آواتارهای مجاز',
        FieldKind.stringList,
        ltr: true,
        itemPattern: _avatarRe,
      ),
    ],
  ),
  GroupSpec(
    'privacy',
    'حریم خصوصی',
    FLucideIcons.eye,
    AppColors.purple,
    description: 'مقادیر پیش‌فرض نمایش اطلاعات پروفایل کاربران جدید.',
    fields: [
      const FieldSpec(
        'defaults',
        'پیش‌فرض‌های نمایش',
        FieldKind.boolMap,
        options: {
          'show_codm_uid': 'نمایش شناسه بازی',
          'show_rank': 'نمایش رتبه',
          'show_score': 'نمایش امتیاز',
          'show_badges': 'نمایش نشان‌ها',
          'show_matches': 'نمایش مسابقات',
          'show_join_date': 'نمایش تاریخ عضویت',
        },
      ),
    ],
  ),
  GroupSpec(
    'retention',
    'نگهداری داده‌ها',
    FLucideIcons.clock,
    AppColors.teal,
    fields: [
      const FieldSpec(
        'operational_log_days',
        'نگهداری لاگ‌های عملیاتی',
        FieldKind.integer,
        unit: _day,
      ),
      const FieldSpec(
        'rate_limit_rows_hours',
        'نگهداری سوابق محدودیت نرخ',
        FieldKind.integer,
        unit: _hour,
      ),
      const FieldSpec(
        'idempotency_days',
        'نگهداری کلیدهای یکتایی',
        FieldKind.integer,
        unit: _day,
      ),
    ],
  ),
];

/// Lookup by group key; unknown groups get a generic spec.
GroupSpec groupSpec(String key) {
  for (final g in settingsSchema) {
    if (g.key == key) return g;
  }
  if (key == 'modules') {
    return const GroupSpec(
      'modules',
      'ماژول‌ها',
      FLucideIcons.toggleLeft,
      AppColors.green,
    );
  }
  return GroupSpec(key, key, FLucideIcons.slidersHorizontal, AppColors.blue);
}

/// Spec for [key] in [group]; unknown keys are inferred from the value.
FieldSpec fieldSpec(GroupSpec group, String key, Object? value) {
  final known = group.field(key);
  if (known != null) return known;
  final kind = switch (value) {
    bool() => FieldKind.boolean,
    int() => FieldKind.integer,
    String() => FieldKind.text,
    null => FieldKind.nullableText,
    _ => FieldKind.json,
  };
  return FieldSpec(key, key, kind, ltr: true);
}
