/// Centralised Persian UI strings.
///
/// Every user-facing string in the app lives here (or in `labels.dart` for
/// value → label lookups) so wording stays consistent across screens.
/// Server messages (the API `message` field and validation errors) are shown
/// verbatim because the backend already returns natural Persian text.
abstract final class S {
  // ── App ───────────────────────────────────────────────────────────────────
  static const appName = 'کیل‌زون';
  static const appTagline = 'پنل مالک سامانه';
  static const brand = 'KILLZONE';

  // ── Common actions ────────────────────────────────────────────────────────
  static const save = 'ذخیره';
  static const saveChanges = 'ذخیره تغییرات';
  static const cancel = 'انصراف';
  static const confirm = 'تأیید';
  static const close = 'بستن';
  static const retry = 'تلاش دوباره';
  static const create = 'ایجاد';
  static const add = 'افزودن';
  static const edit = 'ویرایش';
  static const delete = 'حذف';
  static const remove = 'حذف';
  static const back = 'بازگشت';
  static const next = 'بعدی';
  static const previous = 'قبلی';
  static const search = 'جست‌وجو';
  static const select = 'انتخاب کنید';
  static const clearSelection = 'پاک کردن انتخاب';
  static const showPassword = 'نمایش رمز عبور';
  static const hidePassword = 'پنهان کردن رمز عبور';
  static const tabsLabel = 'بخش‌ها';
  static const selectAll = 'انتخاب همه';
  static const deselectAll = 'لغو همه';
  static const apply = 'اعمال';
  static const refresh = 'به‌روزرسانی';
  static const all = 'همه';
  static const yes = 'بله';
  static const no = 'خیر';
  static const none = 'هیچ‌کدام';
  static const notSet = 'تعیین نشده';
  static const unlimited = 'نامحدود';
  static const copy = 'رونوشت';
  static const copied = 'رونوشت برداشته شد.';
  static const loading = 'در حال بارگذاری…';
  static const sending = 'در حال ارسال…';
  static const done = 'انجام شد';
  static const details = 'جزئیات';
  static const optional = 'اختیاری';
  static const required = 'الزامی';

  // ── Navigation ────────────────────────────────────────────────────────────
  static const navDashboard = 'داشبورد';
  static const navStaff = 'کارکنان';
  static const navSecurity = 'امنیت';
  static const navSettings = 'تنظیمات';
  static const navMore = 'بیشتر';

  // ── Generic states ────────────────────────────────────────────────────────
  static const emptyTitle = 'موردی برای نمایش وجود ندارد';
  static const emptyFiltered = 'با این فیلتر موردی پیدا نشد.';
  static const errorTitle = 'مشکلی پیش آمد';
  static const permissionDeniedTitle = 'دسترسی مجاز نیست';
  static const permissionDeniedBody =
      'این بخش فقط برای مالک سامانه در دسترس است. اگر فکر می‌کنید اشتباهی رخ داده، دوباره وارد شوید.';
  static const moduleDisabledTitle = 'این بخش غیرفعال است';
  static const pageOf = 'صفحه {page} از {total}';
  static const totalItems = '{count} مورد';
  static const updatedAt = 'به‌روزرسانی: {time}';
  static const requestId = 'شناسه درخواست';

  // ── Network / client-side errors ──────────────────────────────────────────
  static const errNetwork =
      'اتصال به سرور برقرار نشد. اتصال اینترنت خود را بررسی کنید و دوباره تلاش کنید.';
  static const errTimeout =
      'پاسخ سرور بیش از حد طول کشید. لطفاً دوباره تلاش کنید.';
  static const errServer =
      'خطای داخلی سرور رخ داد. لطفاً کمی بعد دوباره تلاش کنید.';
  static const errUnknown = 'خطای ناشناخته‌ای رخ داد. لطفاً دوباره تلاش کنید.';
  static const errBadResponse = 'پاسخ نامعتبری از سرور دریافت شد.';
  static const errCancelled = 'درخواست لغو شد.';
  static const errSessionExpired =
      'نشست شما پایان یافته است. لطفاً دوباره وارد شوید.';
  static const errNotOwner =
      'این برنامه فقط برای مالک سامانه است. حساب‌های مدیر از پنل مدیریت استفاده کنند.';
  static const errRetryAfter = 'لطفاً {seconds} ثانیه دیگر تلاش کنید.';

  // ── Client-side validation ────────────────────────────────────────────────
  static const vRequired = 'تکمیل این فیلد الزامی است.';
  static const vEmail = 'نشانی ایمیل معتبر نیست.';
  static const vInteger = 'یک عدد صحیح معتبر وارد کنید.';
  static const vMinLength = 'حداقل {min} نویسه وارد کنید.';
  static const vMaxLength = 'حداکثر {max} نویسه مجاز است.';
  static const vRange = 'عددی بین {min} و {max} وارد کنید.';
  static const vMin = 'عدد باید حداقل {min} باشد.';
  static const vPasswordWeak =
      'رمز عبور باید حداقل ۱۲ نویسه و شامل حرف و رقم انگلیسی باشد.';
  static const vPasswordSame = 'رمز عبور جدید باید با رمز فعلی متفاوت باشد.';
  static const vPasswordMismatch = 'تکرار رمز عبور با رمز جدید یکسان نیست.';
  static const vUuid = 'شناسه باید یک UUID معتبر باشد.';
  static const vCode = 'فقط حروف کوچک انگلیسی، عدد و زیرخط (_) مجاز است.';
  static const vIp = 'نشانی IP معتبر نیست.';
  static const vPermissionsRequired = 'حداقل یک مجوز انتخاب کنید.';
  static const vHost = 'نام میزبان معتبر نیست.';
  static const vAvatarKey =
      'فقط حروف کوچک انگلیسی، عدد و زیرخط (۲ تا ۶۴ نویسه) مجاز است.';
  static const vCardNumber = 'شماره کارت باید ۱۶ رقم باشد.';

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const loginTitle = 'ورود مالک سامانه';
  static const loginSubtitle = 'با نام کاربری و رمز عبور حساب مالک وارد شوید.';
  static const username = 'نام کاربری';
  static const usernameHint = 'مثلاً owner';
  static const password = 'رمز عبور';
  static const login = 'ورود';
  static const loggingIn = 'در حال ورود…';
  static const noRecoveryNote =
      'بازیابی رمز عبور برای حساب‌های کارکنان وجود ندارد. در صورت فراموشی، از طریق سرور نصب، دسترسی را بازیابی کنید.';
  static const logout = 'خروج از حساب';
  static const logoutConfirmTitle = 'خروج از حساب';
  static const logoutConfirmBody =
      'از این دستگاه خارج می‌شوید و برای ادامه باید دوباره وارد شوید.';
  static const changePassword = 'تغییر رمز عبور';
  static const changePasswordForcedTitle = 'تغییر رمز عبور موقت';
  static const changePasswordForcedBody =
      'برای ادامه باید رمز عبور موقت خود را تغییر دهید.';
  static const changePasswordHint =
      'رمز جدید باید حداقل ۱۲ نویسه و شامل حرف و عدد باشد. پس از تغییر، نشست‌های دیگر شما بسته می‌شوند.';
  static const currentPassword = 'رمز عبور فعلی';
  static const newPassword = 'رمز عبور جدید';
  static const repeatNewPassword = 'تکرار رمز عبور جدید';
  static const bootFailedTitle = 'اتصال به سرور ممکن نشد';
  static const account = 'حساب کاربری';
  static const accountType = 'نوع حساب';
  static const email = 'ایمیل';
  static const status = 'وضعیت';
  static const role = 'نقش';
  static const lastLogin = 'آخرین ورود';
  static const createdAt = 'تاریخ ایجاد';
  static const neverLoggedIn = 'هنوز وارد نشده';
  static const ownerHoldsAll = 'مالک سامانه همه مجوزها را دارد.';
  static const apiServer = 'نشانی سرور';

  // ── Dashboard ─────────────────────────────────────────────────────────────
  static const dashboardTitle = 'داشبورد';
  static const dashUsers = 'کاربران';
  static const dashUsersTotal = 'کل کاربران';
  static const dashUsersNew7 = 'عضو جدید در ۷ روز اخیر';
  static const dashRooms = 'اتاق‌ها';
  static const dashWallet = 'تعهدات کیف پول';
  static const dashAvailable = 'موجودی آزاد';
  static const dashReserved = 'موجودی رزروشده';
  static const dashDeposits = 'واریزها';
  static const dashPendingCount = 'در انتظار بررسی';
  static const dashPendingAmount = 'مبلغ در انتظار';
  static const dashApproved30 = 'تأییدشده در ۳۰ روز اخیر';
  static const dashWithdrawals = 'برداشت‌ها';
  static const dashOpenCount = 'درخواست باز';
  static const dashOpenAmount = 'مبلغ باز';
  static const dashTickets = 'تیکت‌ها';
  static const dashTicketsPending = 'در انتظار';
  static const dashTicketsOpen = 'باز';
  static const dashSecurity = 'امنیت';
  static const dashEvents24 = 'رویدادهای ۲۴ ساعت اخیر';
  static const dashActiveBlocks = 'IP مسدود فعال';
  static const dashRecentCritical = 'آخرین رویدادهای بحرانی';
  static const dashNoCritical = 'رویداد بحرانی اخیری ثبت نشده است.';
  static const dashRevenue = 'درآمد پلتفرم';
  static const dashRevenueNet = 'خالص درآمد';
  static const dashFeesCollected = 'کارمزد دریافتی';
  static const dashFeesReversed = 'کارمزد برگشتی';
  static const dashRemainders = 'باقی‌مانده تسویه‌ها';
  static const dashGeneratedAt = 'زمان تهیه گزارش';
  static const dashNoData = 'داده‌ای ثبت نشده';

  // ── Admins ────────────────────────────────────────────────────────────────
  static const adminsTitle = 'مدیران';
  static const staffTitle = 'کارکنان و دسترسی‌ها';
  static const adminsEmpty = 'هنوز حساب مدیری ساخته نشده است.';
  static const adminCreate = 'افزودن مدیر';
  static const adminCreateBody =
      'نام کاربری و رمز عبور موقت به‌صورت خودکار ساخته و فقط به ایمیل مدیر ارسال می‌شود. اگر ارسال ایمیل ناموفق باشد، حسابی ساخته نمی‌شود.';
  static const adminEmail = 'ایمیل مدیر';
  static const adminRoleOptional = 'نقش (اختیاری)';
  static const noRole = 'بدون نقش';
  static const adminDetail = 'جزئیات مدیر';
  static const adminChangeRole = 'تغییر نقش';
  static const adminDisable = 'غیرفعال‌سازی حساب';
  static const adminDisableBody =
      'حساب این مدیر غیرفعال می‌شود و همه نشست‌های او فوراً پایان می‌یابد.';
  static const adminEnable = 'فعال‌سازی حساب';
  static const adminEnableBody = 'این مدیر دوباره می‌تواند وارد شود.';
  static const adminResetPassword = 'صدور رمز عبور موقت';
  static const adminResetPasswordBody =
      'رمز عبور موقت جدید به ایمیل مدیر ارسال می‌شود، نشست‌های فعلی او بسته می‌شود و باید در ورود بعدی رمز را تغییر دهد.';
  static const adminSessions = 'نشست‌های این مدیر';
  static const adminMustChange = 'رمز موقت';
  static const adminPermissions = 'مجوزهای مؤثر';
  static const adminNoPermissions = 'این مدیر هیچ مجوزی ندارد.';
  static const filterStatus = 'فیلتر وضعیت';

  // ── Roles / permissions ───────────────────────────────────────────────────
  static const rolesTitle = 'نقش‌ها';
  static const rolesEmpty = 'نقشی تعریف نشده است.';
  static const roleCreate = 'نقش جدید';
  static const roleEdit = 'ویرایش نقش';
  static const roleName = 'نام نقش';
  static const roleDescription = 'توضیحات';
  static const rolePermissions = 'مجوزها';
  static const roleBuiltin = 'پیش‌فرض';
  static const roleAdminsCount = '{count} مدیر';
  static const roleDelete = 'حذف نقش';
  static const roleDeleteBody =
      'این نقش برای همیشه حذف می‌شود. نقش‌های پیش‌فرض و نقش‌هایی که به مدیری اختصاص دارند قابل حذف نیستند.';
  static const roleNotFound = 'نقش مورد نظر یافت نشد.';
  static const roleBuiltinNote =
      'این نقش پیش‌فرض است؛ می‌توانید نام و مجوزهایش را تغییر دهید اما قابل حذف نیست.';
  static const permissionsTitle = 'فهرست مجوزها';
  static const permissionOwnerOnly = 'ویژه مالک';
  static const permissionOwnerOnlyNote =
      'مجوزهای ویژه مالک هرگز به نقش‌ها اختصاص داده نمی‌شوند.';
  static const selectedCount = '{count} مورد انتخاب شده';

  // ── Modules ───────────────────────────────────────────────────────────────
  static const modulesTitle = 'ماژول‌ها';
  static const modulesBody =
      'غیرفعال کردن یک ماژول هیچ داده‌ای را حذف نمی‌کند؛ فقط عملیات جدید کاربران متوقف می‌شود و کارکنان می‌توانند کارهای در جریان را تکمیل کنند.';
  static const modulesUnsaved = '{count} تغییر ذخیره‌نشده';

  // ── Password confirmation ─────────────────────────────────────────────────
  static const confirmPasswordTitle = 'تأیید با رمز عبور';
  static const confirmPasswordBody =
      'این تغییر حساس است. برای ادامه، رمز عبور حساب مالک را وارد کنید.';
  static const confirmPasswordField = 'رمز عبور مالک';

  // ── Settings ──────────────────────────────────────────────────────────────
  static const settingsTitle = 'تنظیمات سامانه';
  static const settingsGroups = 'گروه‌های تنظیمات';
  static const settingsSensitive = 'حساس';
  static const settingsSensitiveNote =
      'ذخیره این گروه نیازمند تأیید با رمز عبور مالک است.';
  static const settingsNoChanges = 'تغییری برای ذخیره وجود ندارد.';
  static const settingsSecretMasked =
      'مقدار فعلی محرمانه است و نمایش داده نمی‌شود. برای تغییر، مقدار جدید را وارد کنید.';
  static const settingsKeysCount = '{count} تنظیم';
  static const settingsDiscard = 'بازگردانی تغییرات';
  static const settingsUnknownJson =
      'این مقدار ساختار پیچیده دارد و به‌صورت JSON ویرایش می‌شود.';
  static const settingsInvalidJson = 'JSON وارد شده معتبر نیست.';
  static const settingsAddItem = 'افزودن مورد';
  static const settingsNewItem = 'مقدار جدید';
  static const settingsListEmpty = 'فهرست خالی است.';
  static const settingsRequests = 'تعداد درخواست';
  static const settingsWindow = 'بازه (ثانیه)';
  static const settingsMin = 'حداقل';
  static const settingsMax = 'حداکثر';
  static const settingsBank = 'نام بانک';
  static const settingsCardNumber = 'شماره کارت';
  static const settingsHolder = 'نام صاحب حساب';
  static const settingsAddCard = 'افزودن کارت';
  static const settingsCardN = 'کارت {n}';
  static const settingsUnit = 'واحد: {unit}';
  static const settingsCancelRefund = 'بازپرداخت هنگام لغو اتاق (واحد پایه)';
  static const settingsLeaveAllowed = 'اجازه انصراف بازیکن';
  static const settingsLeaveRefund = 'بازپرداخت هنگام انصراف (واحد پایه)';
  static const settingsBpsHint = '۱۰۰۰ = ۱۰٪';
  static const settingsToolsTitle = 'آزمون اتصال‌ها';
  static const settingsModulesShortcut = 'روشن و خاموش کردن بخش‌های سامانه';

  // ── SMTP / push tests ─────────────────────────────────────────────────────
  static const toolsTitle = 'آزمون اتصال‌ها';
  static const smtpTest = 'آزمون ایمیل (SMTP)';
  static const smtpTestBody =
      'یک ایمیل آزمایشی با تنظیمات فعلی SMTP به نشانی زیر ارسال می‌شود.';
  static const smtpTestTo = 'ایمیل گیرنده';
  static const smtpSend = 'ارسال ایمیل آزمایشی';
  static const pushTest = 'آزمون اعلان (Firebase)';
  static const pushTestBody =
      'پیکربندی Firebase و دسترسی به فایل اعتبارنامه بررسی می‌شود. اعلان‌های درون‌برنامه‌ای در هر حال فعال هستند.';
  static const pushRun = 'بررسی پیکربندی Firebase';
  static const pushProject = 'شناسه پروژه';
  static const pushFailReason = 'علت';

  // ── Sessions ──────────────────────────────────────────────────────────────
  static const sessionsTitle = 'نشست‌ها';
  static const sessionsLookup = 'جست‌وجوی نشست‌های یک حساب';
  static const sessionsLookupBody =
      'نوع حساب و شناسه عمومی (UUID) آن را وارد کنید تا نشست‌هایش نمایش داده شود.';
  static const sessionsAccountType = 'نوع حساب';
  static const sessionsAccountId = 'شناسه حساب (UUID)';
  static const sessionsIncludeRevoked = 'نمایش نشست‌های پایان‌یافته';
  static const sessionsShow = 'نمایش نشست‌ها';
  static const sessionsEmpty = 'نشستی برای این حساب پیدا نشد.';
  static const sessionsRevokeAll = 'پایان همه نشست‌ها';
  static const sessionsRevokeAllBody =
      'همه نشست‌های این حساب فوراً پایان می‌یابد و باید دوباره وارد شود.';
  static const sessionRevoke = 'پایان نشست';
  static const sessionRevokeBody = 'این نشست فوراً پایان می‌یابد.';
  static const sessionCurrent = 'نشست فعلی';
  static const sessionRevoked = 'پایان‌یافته';
  static const sessionActive = 'فعال';
  static const sessionDevice = 'دستگاه';
  static const sessionUnknownDevice = 'دستگاه نامشخص';
  static const sessionIp = 'IP ورود';
  static const sessionLastIp = 'آخرین IP';
  static const sessionLoginAt = 'زمان ورود';
  static const sessionLastActive = 'آخرین فعالیت';
  static const sessionRevokedAt = 'زمان پایان';
  static const sessionAppVersion = 'نسخه برنامه';
  static const sessionsRevokedCount = '{count} نشست پایان یافت.';

  // ── IP blocks ─────────────────────────────────────────────────────────────
  static const ipBlocksTitle = 'مسدودسازی IP';
  static const ipBlocksEmpty = 'هیچ نشانی IP مسدود نشده است.';
  static const ipBlockCreate = 'مسدود کردن IP';
  static const ipAddress = 'نشانی IP';
  static const ipReason = 'دلیل';
  static const ipReasonHint = 'حداقل ۳ نویسه';
  static const ipExpires = 'پایان مسدودیت';
  static const ipPermanent = 'دائمی';
  static const ipPermanentToggle = 'مسدودیت دائمی';
  static const ipDurationHours = 'مدت مسدودیت (ساعت)';
  static const ipSelfNote = 'نشانی IP فعلی خودتان قابل مسدود کردن نیست.';
  static const ipUnblock = 'رفع مسدودیت';
  static const ipUnblockBody =
      'این نشانی از فهرست مسدود خارج می‌شود؛ سابقه آن حفظ می‌شود.';
  static const ipUnblockReason = 'دلیل رفع مسدودیت (اختیاری)';
  static const ipFilterActive = 'فعال';
  static const ipFilterInactive = 'غیرفعال';
  static const ipSearchHint = 'جست‌وجوی نشانی IP';
  static const ipSource = 'منبع';
  static const ipUnblockedAt = 'زمان رفع';
  static const ipExpiresAt = 'انقضا';

  // ── Rank tiers ────────────────────────────────────────────────────────────
  static const tiersTitle = 'سطوح رتبه';
  static const tiersBody =
      'سطوح باید از امتیاز ۰ شروع شوند و پیوسته باشند (حداقل هر سطح برابر حداکثر سطح قبلی). فقط آخرین سطح می‌تواند سقف نداشته باشد. پس از ذخیره، رتبه کاربران فوراً بازمحاسبه می‌شود.';
  static const tiersLoadFailed =
      'سطوح فعلی دریافت نشد. می‌توانید پیکربندی را از نو بسازید؛ ذخیره، کل سطوح فعلی را جایگزین می‌کند.';
  static const tierName = 'نام سطح';
  static const tierMin = 'حداقل امتیاز';
  static const tierMax = 'حداکثر امتیاز';
  static const tierMaxHint = 'خالی = بدون سقف';
  static const tierLeaderboard = 'اندازه جدول رده‌بندی';
  static const tierLeaderboardHint = '۱ تا ۵۰۰ (خالی = پیش‌فرض)';
  static const tierAdd = 'افزودن سطح';
  static const tierNumber = 'سطح {n}';
  static const tierRemove = 'حذف سطح';
  static const tiersSaveConfirmTitle = 'جایگزینی سطوح رتبه';
  static const tiersSaveConfirmBody =
      'کل پیکربندی سطوح جایگزین می‌شود و رتبه همه کاربران بر اساس آن بازمحاسبه خواهد شد.';
  static const tiersEmpty = 'هنوز سطحی تعریف نشده است.';
  static const tierGapError = 'حداقل این سطح باید برابر حداکثر سطح قبلی باشد.';
  static const tierFirstZero = 'سطح اول باید از امتیاز ۰ شروع شود.';
  static const tierMaxGreater = 'حداکثر باید بیشتر از حداقل باشد.';
  static const tierOnlyLastUnbounded = 'فقط آخرین سطح می‌تواند بدون سقف باشد.';
  static const tierDuplicateName = 'نام سطوح نباید تکراری باشد.';

  // ── Seasons ───────────────────────────────────────────────────────────────
  static const seasonsTitle = 'فصل‌ها';
  static const seasonCurrent = 'فصل جاری';
  static const seasonNumber = 'شماره فصل';
  static const seasonStarts = 'شروع';
  static const seasonEnds = 'پایان';
  static const seasonRemaining = 'زمان باقی‌مانده';
  static const seasonRule = 'قاعده تغییر فصل';
  static const seasonRuleValue = 'امتیاز هر کاربر نصف می‌شود (گرد به پایین).';
  static const seasonConfig = 'پیکربندی فصل';
  static const seasonLength = 'طول فصل (روز)';
  static const seasonLengthHint = '۱ تا ۳۶۵ روز';
  static const seasonAutoRollover = 'تغییر خودکار فصل';
  static const seasonAutoRolloverDesc =
      'با پایان زمان فصل، فصل جدید به‌طور خودکار آغاز می‌شود.';
  static const seasonApplyCurrent = 'اعمال روی فصل جاری';
  static const seasonApplyCurrentDesc =
      'زمان پایان فصل جاری بر اساس طول جدید دوباره تنظیم می‌شود.';
  static const seasonRollover = 'آغاز فصل جدید';
  static const seasonRolloverBody =
      'رده‌بندی، رتبه‌ها و امتیازهای فصل فعلی بایگانی می‌شوند و امتیاز همه کاربران نصف می‌شود. این عملیات برگشت‌پذیر نیست.';
  static const seasonRolloverConfirmCheck =
      'متوجه هستم که این عملیات برگشت‌ناپذیر است.';
  static const seasonRolloverResult =
      'فصل {from} بسته و فصل {to} آغاز شد؛ {users} کاربر تحت تأثیر قرار گرفتند.';
  static const seasonArchivedAt = 'زمان بایگانی';
  static const daysLeft = '{days} روز';
  static const hoursLeft = '{hours} ساعت';
  static const lessThanHour = 'کمتر از یک ساعت';

  // ── Ticket categories ─────────────────────────────────────────────────────
  static const ticketCategoriesTitle = 'دسته‌بندی تیکت‌ها';
  static const ticketCategoriesEmpty = 'دسته‌بندی‌ای تعریف نشده است.';
  static const ticketCategoryCreate = 'دسته‌بندی جدید';
  static const ticketCategoryEdit = 'ویرایش دسته‌بندی';
  static const ticketCategoryCode = 'کد یکتا';
  static const ticketCategoryCodeHint = 'مثلاً payments';
  static const ticketCategoryCodeNote = 'کد پس از ایجاد قابل تغییر نیست.';
  static const ticketCategoryName = 'نام نمایشی';
  static const ticketCategoryActive = 'فعال';
  static const ticketCategoryActiveDesc =
      'دسته‌بندی غیرفعال برای ثبت تیکت جدید نمایش داده نمی‌شود.';
  static const ticketCategorySort = 'ترتیب نمایش';
  static const ticketCategorySortHint = '۰ تا ۱۰۰۰';
  static const inactive = 'غیرفعال';
  static const active = 'فعال';

  // ── App releases (in-app update) ──────────────────────────────────────────
  static const releasesTitle = 'به‌روزرسانی اپلیکیشن';
  static const releasesSubtitle = 'انتشار نسخهٔ جدید برای کاربران';
  static const releasesIntro =
      'هر نسخه‌ای که اینجا منتشر شود، در اپلیکیشن کاربران با یادداشت‌های انتشار نمایش داده می‌شود و بدون حذف برنامه، روی نسخهٔ قبلی نصب می‌شود.';
  static const releasesEmpty = 'هنوز نسخه‌ای منتشر نشده است.';
  static const releaseCreate = 'انتشار نسخهٔ جدید';
  static const releaseEdit = 'ویرایش نسخه';
  static const releaseLatest = 'آخرین نسخه';
  static const releasePublished = 'منتشرشده';
  static const releaseDraft = 'پیش‌نویس';
  static const releaseMandatory = 'اجباری';
  static const releaseOptional = 'اختیاری';
  static const releaseBuild = 'ساخت {build}';
  static const releaseMinBuildTag = 'حداقل ساخت {build}';
  static const releasePlatform = 'سیستم‌عامل';
  static const releaseApkSection = 'فایل APK';
  static const releaseApkPick = 'انتخاب فایل APK';
  static const releaseApkReplace = 'انتخاب فایل دیگر';
  static const releaseApkReading = 'در حال خواندن فایل…';
  static const releaseApkHint =
      'فایل APK امضاشده را انتخاب کنید تا شمارهٔ نسخه، شمارهٔ ساخت، حجم و SHA-256 به‌طور خودکار پر شوند. فایل از این دستگاه ارسال نمی‌شود.';
  static const releaseApkRead =
      'اطلاعات از فایل خوانده شد. شمارهٔ ساخت و نسخه مطابق فایل قفل شده‌اند.';
  static const releaseApkPackage = 'شناسهٔ بسته';
  static const releaseApkNotZip = 'این فایل یک APK معتبر نیست.';
  static const releaseApkNoManifest =
      'فایل AndroidManifest.xml در این APK پیدا نشد.';
  static const releaseApkUnreadable =
      'اطلاعات نسخه از این APK خوانده نشد؛ شمارهٔ ساخت و نسخه را دستی وارد کنید.';
  static const releaseApkWrongPackage =
      'شناسهٔ بستهٔ این فایل ({found}) با اپلیکیشن کاربران ({expected}) یکی نیست و روی آن نصب نمی‌شود.';
  static const releaseApkBuildMismatch =
      'شمارهٔ ساخت این فایل ({found}) با شمارهٔ ساخت این نسخه ({expected}) یکی نیست.';
  static const releaseVersionSection = 'نسخه';
  static const releaseVersionName = 'شمارهٔ نسخه';
  static const releaseVersionNameHint = 'مثلاً 1.4.0';
  static const releaseVersionNameDesc =
      'همان نسخه‌ای که به کاربران نمایش داده می‌شود.';
  static const releaseBuildNumber = 'شمارهٔ ساخت (versionCode)';
  static const releaseBuildNumberHint = 'مثلاً 14';
  static const releaseBuildNumberDesc =
      'باید از نسخهٔ نصب‌شده بزرگ‌تر باشد و پس از ثبت قابل تغییر نیست.';
  static const releaseBuildNotNewer =
      'شمارهٔ ساخت باید بزرگ‌تر از آخرین نسخه ({build}) باشد تا کاربران آن را دریافت کنند.';
  static const releaseDownloadSection = 'لینک دانلود';
  static const releaseDownloadUrl = 'لینک https فایل APK';
  static const releaseDownloadUrlDesc =
      'همین فایل را روی هاست یا CDN بارگذاری کنید و لینک مستقیم https آن را اینجا وارد کنید.';
  static const releaseFileSize = 'حجم فایل (بایت)';
  static const releaseSha256 = 'SHA-256';
  static const releaseSha256Desc =
      'اپلیکیشن کاربران فایلی را که با این مقدار نخواند نصب نمی‌کند.';
  static const releaseNotesSection = 'یادداشت‌های انتشار';
  static const releaseTitle = 'عنوان';
  static const releaseTitleHint = 'مثلاً بهبود سرعت و رفع اشکال';
  static const releaseNotes = 'چه چیزهایی تغییر کرده است';
  static const releaseNotesHint = 'هر تغییر را در یک خط بنویسید.';
  static const releaseRulesSection = 'اجباری بودن';
  static const releaseIsMandatory = 'به‌روزرسانی اجباری';
  static const releaseIsMandatoryDesc =
      'همهٔ کاربرانی که نسخهٔ قدیمی‌تری دارند، تا نصب این نسخه نمی‌توانند از برنامه استفاده کنند.';
  static const releaseMinSupported = 'حداقل ساخت پشتیبانی‌شده';
  static const releaseMinSupportedHint = 'خالی = بدون حداقل';
  static const releaseMinSupportedDesc =
      'کاربرانی که شمارهٔ ساختشان کمتر از این عدد است، باید به‌روزرسانی کنند؛ بقیه می‌توانند آن را به بعد موکول کنند.';
  static const releaseMinTooHigh =
      'حداقل ساخت نمی‌تواند بیشتر از شمارهٔ ساخت همین نسخه باشد.';
  static const releasePublishNow = 'انتشار برای کاربران';
  static const releasePublishNowDesc =
      'اگر خاموش باشد، نسخه به‌صورت پیش‌نویس ذخیره می‌شود و کاربران آن را نمی‌بینند.';
  static const releaseSubmit = 'انتشار نسخه';
  static const releaseSaveDraft = 'ذخیرهٔ پیش‌نویس';
  static const releaseArchive = 'بایگانی نسخه';
  static const releaseArchiveBody =
      'این نسخه دیگر به هیچ کاربری پیشنهاد نمی‌شود. این کار برگشت‌پذیر نیست.';
  static const releaseMandatoryConfirmTitle = 'انتشار به‌روزرسانی اجباری';
  static const releaseMandatoryConfirmBody =
      'کاربران نسخه‌های قدیمی‌تر تا این نسخه را نصب نکنند، نمی‌توانند از برنامه استفاده کنند. پیش از انتشار مطمئن شوید لینک دانلود درست کار می‌کند.';
  static const releasePublishedAt = 'زمان انتشار';
  static const releaseNoChanges = 'تغییری برای ذخیره وجود ندارد.';
  static const vVersionName =
      'فقط عدد، حروف انگلیسی و نویسه‌های . - + مجاز است.';
  static const vHttpsUrl = 'یک لینک معتبر که با https:// شروع شود وارد کنید.';
  static const vSha256 = 'SHA-256 باید ۶۴ نویسهٔ هگزادسیمال باشد.';

  // ── More ──────────────────────────────────────────────────────────────────
  static const moreTitle = 'بیشتر';
  static const moreCompetition = 'رقابت';
  static const moreSupport = 'پشتیبانی';
  static const morePlayerApp = 'اپلیکیشن کاربران';
  static const moreAccount = 'حساب من';
  static const moreAbout = 'درباره';
  static const appVersion = 'نسخه برنامه';
}

/// Simple `{name}` placeholder substitution for strings in [S].
String tr(String template, Map<String, Object> args) {
  var out = template;
  args.forEach((key, value) => out = out.replaceAll('{$key}', '$value'));
  return out;
}
