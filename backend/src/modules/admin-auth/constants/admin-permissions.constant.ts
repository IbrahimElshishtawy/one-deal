export interface PermissionCatalogItem {
  key: string;
  module: string;
  labelEn: string;
  labelAr: string;
  descriptionEn: string;
  descriptionAr: string;
  isSensitive?: boolean;
}

export const ADMIN_PERMISSION_CATALOG: PermissionCatalogItem[] = [
  // Overview & Analytics
  {
    key: 'analytics.read',
    module: 'analytics',
    labelEn: 'Read Dashboard & Analytics',
    labelAr: 'قراءة التحليلات ولوحة المعلومات',
    descriptionEn: 'View KPI overview, charts, and aggregated analytics',
    descriptionAr: 'عرض مؤشرات الأداء والرسوم البيانية والتحليلات المجمعة',
  },
  {
    key: 'analytics.export',
    module: 'analytics',
    labelEn: 'Export Analytics Reports',
    labelAr: 'تصدير تقارير التحليلات',
    descriptionEn: 'Export aggregated analytics CSV/JSON reports',
    descriptionAr: 'تصدير تقارير التحليلات بصيغة CSV/JSON',
    isSensitive: true,
  },

  // Users & Seller Accounts
  {
    key: 'users.read',
    module: 'users',
    labelEn: 'Read Users & Accounts',
    labelAr: 'عرض المستخدمين والحسابات',
    descriptionEn: 'View marketplace users and seller accounts',
    descriptionAr: 'استعراض حسابات المستخدمين والتجار',
  },
  {
    key: 'users.update',
    module: 'users',
    labelEn: 'Update Users & Add Notes',
    labelAr: 'تعديل المستخدمين وإضافة الملاحظات',
    descriptionEn:
      'Edit user metadata, seller account status, and add internal notes',
    descriptionAr: 'تعديل بيانات المستخدم وحالة الحساب وإضافة ملاحظات داخلية',
  },
  {
    key: 'users.suspend',
    module: 'users',
    labelEn: 'Suspend / Unsuspend Users',
    labelAr: 'تعليق ورفع تعليق المستخدمين',
    descriptionEn:
      'Temporarily suspend or unsuspend marketplace users and revoke sessions',
    descriptionAr: 'تعليق حساب المستخدم مؤقتاً أو رفع التعليق وإبطال الجلسات',
    isSensitive: true,
  },
  {
    key: 'users.ban',
    module: 'users',
    labelEn: 'Ban / Unban Users',
    labelAr: 'حظر وفك حظر المستخدمين',
    descriptionEn: 'Permanently ban or unban marketplace users',
    descriptionAr: 'حظر المستخدم نهائياً أو فك الحظر',
    isSensitive: true,
  },

  // Listings
  {
    key: 'listings.read',
    module: 'listings',
    labelEn: 'Read Listings',
    labelAr: 'عرض الإعلانات',
    descriptionEn:
      'View all listings regardless of moderation or publication status',
    descriptionAr: 'استعراض كافة الإعلانات بجميع حالاتها',
  },
  {
    key: 'listings.approve',
    module: 'listings',
    labelEn: 'Approve & Restore Listings',
    labelAr: 'اعتماد واستعادة الإعلانات',
    descriptionEn:
      'Approve pending listings and restore hidden/archived listings',
    descriptionAr: 'الموافقة على الإعلانات قيد المراجعة واستعادة المخفية',
  },
  {
    key: 'listings.reject',
    module: 'listings',
    labelEn: 'Reject & Request Listing Changes',
    labelAr: 'رفض الإعلانات وطلب التعديل',
    descriptionEn:
      'Reject non-compliant listings or request modifications from owners',
    descriptionAr: 'رفض الإعلانات المخالفة أو طلب تعديلات من الناشر',
  },
  {
    key: 'listings.hide',
    module: 'listings',
    labelEn: 'Hide / Archive Listings',
    labelAr: 'إخفاء وأرشفة الإعلانات',
    descriptionEn: 'Hide or archive published listings from marketplace search',
    descriptionAr: 'إخفاء أو أرشفة الإعلانات من الظهور في التطبيق',
  },
  {
    key: 'listings.update',
    module: 'listings',
    labelEn: 'Edit, Pin, Feature & Extend Listings',
    labelAr: 'تعديل وتثبيت وتمييز وتمديد الإعلانات',
    descriptionEn:
      'Edit listing fields, extend expiry, pin/feature listings, and set priority',
    descriptionAr: 'تعديل بيانات الإعلان وتمديد مدته وتثبيته وتمييزه وتحديد أولويته',
  },
  {
    key: 'listings.delete',
    module: 'listings',
    labelEn: 'Delete Listings',
    labelAr: 'حذف الإعلانات',
    descriptionEn: 'Soft-delete listings from the platform',
    descriptionAr: 'حذف الإعلانات بشكل منطقي من المنصة',
    isSensitive: true,
  },

  // Live Property Viewings
  {
    key: 'viewings.read',
    module: 'viewings',
    labelEn: 'Read Live Property Viewings',
    labelAr: 'عرض المعاينات الحية للعقارات',
    descriptionEn:
      'View all live property viewings, bookings, statistics, and viewing reports',
    descriptionAr:
      'استعراض كافة المعاينات الحية والحجوزات والإحصائيات وبلاغات المعاينات',
  },
  {
    key: 'viewings.manage',
    module: 'viewings',
    labelEn: 'Moderate & Suspend Property Viewings',
    labelAr: 'إدارة وإيقاف المعاينات الحية المخالفة',
    descriptionEn:
      'Suspend violating property viewings, restore viewings, and resolve viewing reports',
    descriptionAr:
      'إيقاف المعاينات المخالفة واستعادتها ومراجعة وحسم بلاغات المعاينات',
    isSensitive: true,
  },

  // Categories
  {
    key: 'categories.read',
    module: 'categories',
    labelEn: 'Read Categories & Attributes',
    labelAr: 'عرض الأقسام والخصائص',
    descriptionEn:
      'View active and inactive categories, subcategories, and dynamic fields',
    descriptionAr: 'عرض الأقسام الرئيسية والفرعية والحقول الديناميكية',
  },
  {
    key: 'categories.create',
    module: 'categories',
    labelEn: 'Create Categories',
    labelAr: 'إنشاء الأقسام',
    descriptionEn: 'Create new root categories and subcategories',
    descriptionAr: 'إنشاء أقسام رئيسية وفرعية جديدة',
  },
  {
    key: 'categories.update',
    module: 'categories',
    labelEn: 'Update Categories & Fields',
    labelAr: 'تعديل الأقسام والخصائص',
    descriptionEn:
      'Edit categories, reorder display order, and configure dynamic attributes',
    descriptionAr: 'تعديل الأقسام وإعادة الترتيب وضبط الحقول الديناميكية',
  },
  {
    key: 'categories.delete',
    module: 'categories',
    labelEn: 'Deactivate / Delete Categories',
    labelAr: 'حذف وتعطيل الأقسام',
    descriptionEn: 'Deactivate or remove unused categories and fields',
    descriptionAr: 'تعطيل أو حذف الأقسام والحقول غير المستخدمة',
    isSensitive: true,
  },

  // Reports & Moderation
  {
    key: 'reports.read',
    module: 'reports',
    labelEn: 'Read Reports & Moderation Logs',
    labelAr: 'عرض البلاغات وسجل المراجعة',
    descriptionEn: 'View abuse reports queue and moderation log history',
    descriptionAr: 'استعراض قائمة البلاغات وسجل قرارات المراجعة',
  },
  {
    key: 'reports.assign',
    module: 'reports',
    labelEn: 'Assign & Prioritize Reports',
    labelAr: 'إسناد وتحديد أولوية البلاغات',
    descriptionEn: 'Assign reports to moderators and update priority levels',
    descriptionAr: 'توزيع البلاغات على المراجعين وتحديد الأولوية',
  },
  {
    key: 'reports.resolve',
    module: 'reports',
    labelEn: 'Resolve / Dismiss / Escalate Reports',
    labelAr: 'حسم وتصعيد البلاغات',
    descriptionEn: 'Resolve, dismiss, escalate reports, and add internal notes',
    descriptionAr: 'حل البلاغات أو رفضها أو تصعيدها وإضافة ملاحظات',
  },

  // Verification
  {
    key: 'verification.read',
    module: 'verification',
    labelEn: 'Read Verification Requests',
    labelAr: 'عرض طلبات التوثيق',
    descriptionEn: 'View seller account verification queue and metadata',
    descriptionAr: 'عرض طلبات توثيق الحسابات وحالتها',
  },
  {
    key: 'verification.documents.read',
    module: 'verification',
    labelEn: 'View Sensitive Verification Documents',
    labelAr: 'الاطلاع على مستندات التوثيق الحساسة',
    descriptionEn:
      'Audited access to view identity and commercial registration files',
    descriptionAr: 'صلاحية مسجلة للاطلاع على ملفات الهوية والسجل التجاري',
    isSensitive: true,
  },
  {
    key: 'verification.review',
    module: 'verification',
    labelEn: 'Review Verification Submissions',
    labelAr: 'مراجعة طلبات ومستندات التوثيق',
    descriptionEn:
      'Claim and review seller verification submissions and individual documents',
    descriptionAr: 'بدء مراجعة طلبات التوثيق وفحص المستندات الفردية',
  },
  {
    key: 'verification.approve',
    module: 'verification',
    labelEn: 'Approve & Assign Verifications',
    labelAr: 'اعتماد وتوزيع التوثيق',
    descriptionEn: 'Approve verification submissions and assign reviewers',
    descriptionAr: 'اعتماد طلبات التوثيق وإسناد المراجعين',
  },
  {
    key: 'verification.reject',
    module: 'verification',
    labelEn: 'Reject / Request Verification Resubmission',
    labelAr: 'رفض أو طلب إعادة تقديم التوثيق',
    descriptionEn:
      'Reject verification requests or request document resubmission',
    descriptionAr: 'رفض طلبات التوثيق أو طلب استكمال المستندات',
  },
  {
    key: 'verification.require_changes',
    module: 'verification',
    labelEn: 'Request Verification Changes',
    labelAr: 'طلب تعديلات على طلب التوثيق',
    descriptionEn:
      'Request targeted corrections or document replacements on seller verification submissions',
    descriptionAr: 'طلب تعديل بيانات أو استبدال مستندات محددة في طلب التوثيق',
  },
  {
    key: 'verification.suspend',
    module: 'verification',
    labelEn: 'Suspend Seller Verification',
    labelAr: 'تعليق توثيق البائع',
    descriptionEn:
      'Suspend an approved seller verification and revoke active verification badges',
    descriptionAr: 'تعليق توثيق البائع المعتمد وإلغاء شارة التوثيق النشطة',
    isSensitive: true,
  },
  {
    key: 'verification.requirements.manage',
    module: 'verification',
    labelEn: 'Manage Seller Verification Requirements',
    labelAr: 'إدارة متطلبات توثيق البائعين',
    descriptionEn:
      'Create, update, version, and deactivate configurable seller verification document requirements',
    descriptionAr: 'إنشاء وتعديل وإصدار وتعطيل متطلبات مستندات توثيق البائعين',
    isSensitive: true,
  },

  // Messaging Oversight
  {
    key: 'messaging.complaints.read',
    module: 'messaging',
    labelEn: 'Read Messaging Complaints',
    labelAr: 'عرض شكاوى المحادثات',
    descriptionEn:
      'View conversation complaints and technical delivery summaries',
    descriptionAr: 'عرض شكاوى المحادثات وحالة التسليم التقنية',
  },
  {
    key: 'chat.oversight.read',
    module: 'messaging',
    labelEn: 'Audited Conversation Inspection',
    labelAr: 'فحص محتوى المحادثات المبلغ عنها',
    descriptionEn:
      'Audited limited access to messages in complained conversations',
    descriptionAr: 'وصول مقيد ومسجل لرسائل المحادثات المرتبطة بشكاوى',
    isSensitive: true,
  },
  {
    key: 'messaging.support.resolve',
    module: 'messaging',
    labelEn: 'Resolve & Escalate Messaging Cases',
    labelAr: 'حل وتصعيد شكاوى المحادثات',
    descriptionEn:
      'Update conversation status or escalate messaging support cases',
    descriptionAr: 'تحديث حالة المحادثة أو تصعيد تذكرة الدعم',
  },

  // Notifications
  {
    key: 'notifications.read',
    module: 'notifications',
    labelEn: 'Read Notification Campaigns',
    labelAr: 'عرض حملات الإشعارات',
    descriptionEn:
      'View campaigns, audience estimates, and delivery statistics',
    descriptionAr: 'عرض حملات الإشعارات وإحصائيات التسليم',
  },
  {
    key: 'notifications.create',
    module: 'notifications',
    labelEn: 'Create & Schedule Campaigns',
    labelAr: 'إنشاء وجدولة الحملات',
    descriptionEn: 'Create notification campaigns and schedule delivery',
    descriptionAr: 'إنشاء حملات إشعارات وجدولتها',
  },
  {
    key: 'notifications.approve',
    module: 'notifications',
    labelEn: 'Approve Notification Campaigns',
    labelAr: 'اعتماد حملات الإشعارات',
    descriptionEn: 'Approve pending notification campaigns for sending',
    descriptionAr: 'اعتماد حملات الإشعارات قبل الإرسال',
  },
  {
    key: 'notifications.send',
    module: 'notifications',
    labelEn: 'Send Notification Campaigns',
    labelAr: 'إرسال حملات الإشعارات',
    descriptionEn: 'Dispatch approved push and in-app notification campaigns',
    descriptionAr: 'إطلاق حملات الإشعارات المعتمدة للمستخدمين',
    isSensitive: true,
  },

  // WhatsApp Management
  {
    key: 'whatsapp.read',
    module: 'whatsapp',
    labelEn: 'Read WhatsApp Dashboard & Logs',
    labelAr: 'عرض لوحة واتساب وسجل الرسائل',
    descriptionEn:
      'View WhatsApp connection status, OTP metrics, delivery logs, templates, and campaigns',
    descriptionAr:
      'عرض حالة اتصال واتساب وإحصائيات رموز التحقق وسجل الرسائل والقوالب والحملات',
  },
  {
    key: 'whatsapp.connect',
    module: 'whatsapp',
    labelEn: 'Manage WhatsApp Device Connection',
    labelAr: 'إدارة ربط جهاز واتساب',
    descriptionEn:
      'Request pairing QR codes, reconnect, and disconnect WhatsApp devices',
    descriptionAr:
      'إنشاء رمز QR للربط وإعادة الاتصال وفصل جهاز واتساب المرتبط',
    isSensitive: true,
  },
  {
    key: 'whatsapp.settings.manage',
    module: 'whatsapp',
    labelEn: 'Manage WhatsApp OTP & Delivery Settings',
    labelAr: 'إدارة إعدادات رموز التحقق والتسليم عبر واتساب',
    descriptionEn:
      'Configure WhatsApp OTP toggle, expiration, cooldown, rate limits, and provider',
    descriptionAr:
      'تعديل تفعيل OTP عبر واتساب ومدة الصلاحية ومهلة الإعادة وحدود الطلبات والمزود',
    isSensitive: true,
  },
  {
    key: 'whatsapp.templates.manage',
    module: 'whatsapp',
    labelEn: 'Manage WhatsApp Message Templates',
    labelAr: 'إدارة قوالب رسائل واتساب',
    descriptionEn: 'Create and update reusable WhatsApp message templates',
    descriptionAr: 'إنشاء وتحديث قوالب رسائل واتساب القابلة لإعادة الاستخدام',
  },
  {
    key: 'whatsapp.messages.send',
    module: 'whatsapp',
    labelEn: 'Send Direct WhatsApp Messages',
    labelAr: 'إرسال رسائل واتساب مباشرة',
    descriptionEn: 'Send direct or template-based WhatsApp messages to customers',
    descriptionAr: 'إرسال رسائل واتساب مباشرة أو باستخدام القوالب للعملاء',
    isSensitive: true,
  },
  {
    key: 'whatsapp.campaigns.manage',
    module: 'whatsapp',
    labelEn: 'Create & Send WhatsApp Campaigns',
    labelAr: 'إنشاء وإرسال حملات واتساب',
    descriptionEn:
      'Preview eligible audiences, create, and dispatch bulk WhatsApp campaigns',
    descriptionAr:
      'معاينة الجمهور المؤهل وإنشاء وإطلاق حملات رسائل واتساب الجماعية',
    isSensitive: true,
  },

  // CMS
  {
    key: 'cms.read',
    module: 'cms',
    labelEn: 'Read CMS Content',
    labelAr: 'عرض محتوى CMS',
    descriptionEn: 'View banners, static pages, FAQs, and revision history',
    descriptionAr:
      'عرض البنرات والصفحات الثابتة والأسئلة الشائعة وسجل التعديلات',
  },
  {
    key: 'cms.manage',
    module: 'cms',
    labelEn: 'Manage & Publish CMS Content',
    labelAr: 'إدارة ونشر محتوى CMS',
    descriptionEn:
      'Create, edit, schedule, publish, unpublish, and archive CMS content',
    descriptionAr: 'إنشاء وتعديل وجدولة ونشر وأرشفة محتوى التطبيق',
  },

  // Admin Accounts
  {
    key: 'admins.read',
    module: 'admins',
    labelEn: 'Read Admin Accounts',
    labelAr: 'عرض حسابات الإدارة',
    descriptionEn: 'View staff user accounts, statuses, and admin activity',
    descriptionAr: 'استعراض حسابات الموظفين وحالاتهم ونشاطهم',
  },
  {
    key: 'admins.create',
    module: 'admins',
    labelEn: 'Invite / Create Admin Accounts',
    labelAr: 'إنشاء ودعوة حسابات الإدارة',
    descriptionEn: 'Create or invite new administrative staff accounts',
    descriptionAr: 'إنشاء ودعوة موظفين جدد للوحة الإدارة',
    isSensitive: true,
  },
  {
    key: 'admins.update',
    module: 'admins',
    labelEn: 'Manage Admin Accounts & Sessions',
    labelAr: 'تعديل حسابات الإدارة والجلسات',
    descriptionEn:
      'Suspend, disable, activate admins, assign roles, revoke sessions, reset MFA',
    descriptionAr: 'تعليق وتفعيل وتعديل الموظفين وإبطال الجلسات وإعادة ضبط MFA',
    isSensitive: true,
  },

  // Roles & Permissions
  {
    key: 'roles.read',
    module: 'roles',
    labelEn: 'Read Roles & Permissions',
    labelAr: 'عرض الأدوار والصلاحيات',
    descriptionEn:
      'View staff roles, permission catalog, and effective permissions',
    descriptionAr: 'استعراض الأدوار ودليل الصلاحيات والصلاحيات الفعلية',
  },
  {
    key: 'roles.create',
    module: 'roles',
    labelEn: 'Create & Clone Roles',
    labelAr: 'إنشاء واستنساخ الأدوار',
    descriptionEn: 'Create or clone administrative roles',
    descriptionAr: 'إنشاء أدوار جديدة أو استنساخ الأدوار القائمة',
    isSensitive: true,
  },
  {
    key: 'roles.update',
    module: 'roles',
    labelEn: 'Update Role Permissions',
    labelAr: 'تعديل صلاحيات الأدوار',
    descriptionEn: 'Modify role metadata and assigned granular permissions',
    descriptionAr: 'تعديل بيانات الأدوار والصلاحيات المرتبطة بها',
    isSensitive: true,
  },
  {
    key: 'roles.delete',
    module: 'roles',
    labelEn: 'Delete Custom Roles',
    labelAr: 'حذف الأدوار المخصصة',
    descriptionEn: 'Delete non-system custom roles with zero active assignees',
    descriptionAr: 'حذف الأدوار المخصصة غير المرتبطة بموظفين',
    isSensitive: true,
  },

  // Audit, System Health, Feature Flags & Settings
  {
    key: 'audit_logs.read',
    module: 'audit_logs',
    labelEn: 'Read Audit Logs',
    labelAr: 'عرض سجلات التدقيق',
    descriptionEn: 'Inspect immutable security and administrative audit logs',
    descriptionAr: 'مراجعة سجل التدقيق الأمني والتشغيلي غير القابل للتعديل',
  },
  {
    key: 'audit_logs.export',
    module: 'audit_logs',
    labelEn: 'Export Audit Logs',
    labelAr: 'تصدير سجلات التدقيق',
    descriptionEn: 'Export filtered audit logs with audited tracking',
    descriptionAr: 'تصدير سجلات التدقيق مع توثيق عملية التصدير',
    isSensitive: true,
  },
  {
    key: 'system_health.read',
    module: 'system_health',
    labelEn: 'Read System Health',
    labelAr: 'مراقبة صحة النظام',
    descriptionEn:
      'View PostgreSQL, PostGIS, Redis, storage, and outbox health telemetry',
    descriptionAr: 'عرض حالة قواعد البيانات وRedis والتخزين والطوابير',
  },
  {
    key: 'feature_flags.read',
    module: 'feature_flags',
    labelEn: 'Read Feature Flags',
    labelAr: 'عرض أعلام الميزات',
    descriptionEn: 'View feature flags and change history',
    descriptionAr: 'عرض إعدادات Feature Flags وسجل تغييراتها',
  },
  {
    key: 'feature_flags.manage',
    module: 'feature_flags',
    labelEn: 'Manage Feature Flags',
    labelAr: 'إدارة أعلام الميزات',
    descriptionEn:
      'Create, toggle, update environment, and delete feature flags',
    descriptionAr: 'إنشاء وتفعيل وتعطيل وتعديل Feature Flags',
    isSensitive: true,
  },
  {
    key: 'settings.read',
    module: 'settings',
    labelEn: 'Read Platform Settings',
    labelAr: 'عرض إعدادات المنصة',
    descriptionEn:
      'View operational platform settings (no infrastructure secrets)',
    descriptionAr: 'عرض إعدادات التشغيل العامة للمنصة',
  },
  {
    key: 'settings.update',
    module: 'settings',
    labelEn: 'Update Platform Settings',
    labelAr: 'تعديل إعدادات المنصة',
    descriptionEn:
      'Modify listing limits, moderation rules, maintenance, and language settings',
    descriptionAr: 'تعديل حدود الإعلانات وقواعد المراجعة والصيانة واللغات',
    isSensitive: true,
  },

  // Mobile App Remote Config & Navigation Management
  {
    key: 'mobile_config.read',
    module: 'mobile_config',
    labelEn: 'Read Mobile App Configuration',
    labelAr: 'عرض إعدادات تطبيق الموبايل',
    descriptionEn:
      'View navigation bar, screen layouts, page visibility, and remote config versions',
    descriptionAr: 'عرض إعدادات شريط التنقل وتخطيط الشاشات والصفحات وإصدارات الإعدادات',
  },
  {
    key: 'mobile_config.update',
    module: 'mobile_config',
    labelEn: 'Edit Mobile App Draft Configuration',
    labelAr: 'تعديل مسودات إعدادات تطبيق الموبايل',
    descriptionEn:
      'Create and update draft navigation, layout, UI controls, and remote config settings',
    descriptionAr: 'إنشاء وتعديل مسودات شريط التنقل وتخطيط الشاشات وعناصر الواجهة',
  },
  {
    key: 'mobile_config.publish',
    module: 'mobile_config',
    labelEn: 'Publish Mobile App Configuration',
    labelAr: 'نشر إعدادات تطبيق الموبايل',
    descriptionEn:
      'Publish validated mobile configuration snapshots to live app clients',
    descriptionAr: 'نشر إعدادات التطبيق المعتمدة لتصبح فعالة في تطبيق الموبايل',
    isSensitive: true,
  },
  {
    key: 'mobile_config.rollback',
    module: 'mobile_config',
    labelEn: 'Rollback Mobile App Configuration',
    labelAr: 'التراجع عن إعدادات تطبيق الموبايل',
    descriptionEn:
      'Rollback live mobile configuration to a previous verified snapshot',
    descriptionAr: 'استرجاع إصدار سابق معتمد من إعدادات تطبيق الموبايل',
    isSensitive: true,
  },

  // Advertisement Placements & Ranking Engine
  {
    key: 'ad_placements.read',
    module: 'ad_placements',
    labelEn: 'Read Advertisement Placements & Ranking',
    labelAr: 'عرض مواضع الإعلانات وقواعد الترتيب',
    descriptionEn:
      'View ad placements, promotional ad campaigns, and ranking rules',
    descriptionAr: 'عرض مواضع ظهور الإعلانات والحملات الترويجية وقواعد الترتيب',
  },
  {
    key: 'ad_placements.manage',
    module: 'ad_placements',
    labelEn: 'Manage Advertisement Placements & Ranking',
    labelAr: 'إدارة مواضع الإعلانات وقواعد الترتيب',
    descriptionEn:
      'Create, update, and configure ad placements, promotional ads, and ranking weights',
    descriptionAr: 'إنشاء وتعديل مواضع الإعلانات والإعلانات الترويجية وأوزان الترتيب',
  },
  {
    key: 'ad_placements.publish',
    module: 'ad_placements',
    labelEn: 'Publish Ad Placements & Promotions',
    labelAr: 'نشر مواضع الإعلانات والحملات الترويجية',
    descriptionEn:
      'Activate or pause live ad placements and platform promotional ads',
    descriptionAr: 'تفعيل أو إيقاف مواضع الإعلانات والحملات الترويجية المباشرة',
    isSensitive: true,
  },

  // Customer Support & Ticketing & SLA
  {
    key: 'support.tickets.read',
    module: 'support',
    labelEn: 'Read Support Tickets',
    labelAr: 'عرض تذاكر الدعم الفني',
    descriptionEn: 'View customer support tickets, history, and SLA status',
    descriptionAr: 'عرض تذاكر الدعم الفني وسجلها وحالة SLA',
  },
  {
    key: 'support.tickets.create',
    module: 'support',
    labelEn: 'Create Support Tickets',
    labelAr: 'إنشاء تذاكر الدعم الفني',
    descriptionEn: 'Create support tickets on behalf of customers',
    descriptionAr: 'إنشاء تذاكر دعم فني بالنيابة عن العملاء',
  },
  {
    key: 'support.tickets.update',
    module: 'support',
    labelEn: 'Reply & Update Support Tickets',
    labelAr: 'الرد على تذاكر الدعم وتحديثها',
    descriptionEn: 'Reply to customers, add internal notes, and update ticket status',
    descriptionAr: 'الرد على العملاء وإضافة ملاحظات داخلية وتحديث حالة التذكرة',
  },
  {
    key: 'support.tickets.assign',
    module: 'support',
    labelEn: 'Assign & Transfer Support Tickets',
    labelAr: 'تعيين وتحويل تذاكر الدعم',
    descriptionEn: 'Assign tickets to agents or transfer between departments',
    descriptionAr: 'تعيين التذاكر للموظفين أو تحويلها بين الأقسام',
  },
  {
    key: 'support.tickets.escalate',
    module: 'support',
    labelEn: 'Escalate Support Tickets',
    labelAr: 'تصعيد تذاكر الدعم',
    descriptionEn: 'Escalate high-priority or SLA-breached tickets to management',
    descriptionAr: 'تصعيد التذاكر الحرجة أو المتأخرة إلى الإدارة',
  },
  {
    key: 'support.sla.manage',
    module: 'support',
    labelEn: 'Manage Support SLA Policies',
    labelAr: 'إدارة سياسات SLA للدعم',
    descriptionEn: 'Configure response/resolution targets and escalation rules',
    descriptionAr: 'ضبط أزمنة الاستجابة والحل المستهدفة وقواعد التصعيد',
    isSensitive: true,
  },

  // Call Center
  {
    key: 'call_center.read',
    module: 'call_center',
    labelEn: 'Read Call Center Operations',
    labelAr: 'عرض عمليات الكول سنتر',
    descriptionEn: 'View call logs, callback schedules, and agent workload',
    descriptionAr: 'عرض سجلات التواصل وطلبات إعادة الاتصال وأداء الموظفين',
  },
  {
    key: 'call_center.manage',
    module: 'call_center',
    labelEn: 'Manage Call Center Logs & Callbacks',
    labelAr: 'إدارة سجلات الكول سنتر وإعادة الاتصال',
    descriptionEn:
      'Log customer contact outcomes, schedule callbacks, and manage call center queue',
    descriptionAr: 'تسجيل نتائج التواصل مع العملاء وجدولة إعادة الاتصال وإدارة القائمة',
  },

  // Support Live Chat
  {
    key: 'live_chat.read',
    module: 'live_chat',
    labelEn: 'Read Support Live Chats',
    labelAr: 'عرض محادثات الدعم المباشر',
    descriptionEn: 'View active and closed customer support live chat sessions',
    descriptionAr: 'عرض جلسات محادثات الدعم المباشر النشطة والمغلقة',
  },
  {
    key: 'live_chat.manage',
    module: 'live_chat',
    labelEn: 'Handle Support Live Chats',
    labelAr: 'إدارة والرد على محادثات الدعم المباشر',
    descriptionEn:
      'Claim, reply, send canned responses, transfer, close, and convert chats to tickets',
    descriptionAr: 'استلام والرد وإرسال ردود جاهزة وتحويل وإغلاق وتحويل المحادثة لتذكرة',
  },

  // Knowledge Base
  {
    key: 'knowledge_base.read',
    module: 'knowledge_base',
    labelEn: 'Read Knowledge Base',
    labelAr: 'عرض قاعدة المعرفة',
    descriptionEn: 'View internal support articles and published app help guides',
    descriptionAr: 'عرض مقالات المساعدة الداخلية والمنشورة لتطبيق المستخدم',
  },
  {
    key: 'knowledge_base.manage',
    module: 'knowledge_base',
    labelEn: 'Manage Knowledge Base Articles',
    labelAr: 'إدارة مقالات قاعدة المعرفة',
    descriptionEn: 'Create, edit, publish, and organize knowledge base articles',
    descriptionAr: 'إنشاء وتعديل ونشر وتنظيم مقالات قاعدة المعرفة',
  },

  // System Jobs & Emergency Controls
  {
    key: 'system_health.manage',
    module: 'system_health',
    labelEn: 'Manage Queues & Emergency Controls',
    labelAr: 'إدارة الطوابير والتحكم الطارئ للنظام',
    descriptionEn:
      'Retry failed background jobs, toggle maintenance mode, and trigger emergency switches',
    descriptionAr: 'إعادة محاولة المهام الفاشلة وتفعيل الصيانة ومفاتيح الإيقاف الطارئ',
    isSensitive: true,
  },

  // Commerce: Orders, Payments, Disputes & Shipping (Phase 3 RBAC Matrix)
  {
    key: 'orders.read',
    module: 'orders',
    labelEn: 'View Orders',
    labelAr: 'مشاهدة الطلبات',
    descriptionEn: 'View marketplace orders, order items, status history, and shipments',
    descriptionAr: 'عرض طلبات المتجر وعناصر الطلب وسجل الحالات والشحنات',
  },
  {
    key: 'orders.hold',
    module: 'orders',
    labelEn: 'Hold / Pause Order',
    labelAr: 'إيقاف طلب',
    descriptionEn: 'Place an operational hold on an order pending review or investigation',
    descriptionAr: 'إيقاف الطلب مؤقتاً لحين المراجعة التشغيلية أو التحقيق',
    isSensitive: true,
  },
  {
    key: 'orders.cancel',
    module: 'orders',
    labelEn: 'Administrative Order Cancellation',
    labelAr: 'الإلغاء الإداري للطلبات',
    descriptionEn: 'Execute administrative cancellation of eligible orders with audit reason',
    descriptionAr: 'تنفيذ الإلغاء الإداري للطلبات المؤهلة مع توثيق السبب',
    isSensitive: true,
  },
  {
    key: 'orders.override',
    module: 'orders',
    labelEn: 'Exceptional Order Intervention',
    labelAr: 'تدخل استثنائي في الطلبات',
    descriptionEn: 'Perform audited exceptional order state intervention when policy requires it',
    descriptionAr: 'تنفيذ تدخل إداري استثنائي في حالة الطلب مع سجل تدقيق كامل',
    isSensitive: true,
  },
  {
    key: 'payments.read',
    module: 'payments',
    labelEn: 'View Payments & Transfers',
    labelAr: 'عرض المدفوعات والتحويلات',
    descriptionEn: 'View commerce payment attempts, sessions, and transfer proof metadata',
    descriptionAr: 'عرض محاولات الدفع وجلسات الدفع وبيانات إثباتات التحويل',
  },
  {
    key: 'payments.review',
    module: 'payments',
    labelEn: 'Review Payments & Bank Transfers',
    labelAr: 'مراجعة الدفع والتحويلات',
    descriptionEn: 'Approve or reject manual bank/wallet transfer proofs with immutable audit trail',
    descriptionAr: 'اعتماد أو رفض إثباتات التحويل البنكي والمحافظ الإلكترونية بسجل غير قابل للتعديل',
    isSensitive: true,
  },
  {
    key: 'payments.refund',
    module: 'payments',
    labelEn: 'Process Refunds',
    labelAr: 'تنفيذ الاسترداد المالي',
    descriptionEn: 'Approve and execute full or partial refunds against captured payments',
    descriptionAr: 'اعتماد وتنفيذ الاسترداد الكلي أو الجزئي للمدفوعات المؤكدة',
    isSensitive: true,
  },
  {
    key: 'disputes.read',
    module: 'disputes',
    labelEn: 'View Order Disputes',
    labelAr: 'عرض نزاعات الطلبات',
    descriptionEn: 'View buyer/seller order disputes, evidence, and resolution history',
    descriptionAr: 'عرض نزاعات الطلبات بين المشتري والبائع والأدلة وسجل الحلول',
  },
  {
    key: 'disputes.manage',
    module: 'disputes',
    labelEn: 'Manage & Resolve Disputes',
    labelAr: 'إدارة النزاعات',
    descriptionEn: 'Investigate and resolve marketplace order disputes',
    descriptionAr: 'التحقيق في نزاعات الطلبات والفصل فيها',
    isSensitive: true,
  },
  {
    key: 'shipping.manage',
    module: 'shipping',
    labelEn: 'Manage Shipping Policies',
    labelAr: 'تغيير سياسة الشحن',
    descriptionEn: 'Configure platform shipping policies, zones, pricing strategies, and carrier rules',
    descriptionAr: 'إدارة سياسات الشحن للمنصة والمناطق واستراتيجيات التسعير وشركات الشحن',
    isSensitive: true,
  },

  // Unified Transaction Center
  {
    key: 'transactions.read',
    module: 'transactions',
    labelEn: 'Read Transactions & Overview',
    labelAr: 'عرض التعاملات ولوحة المتابعة',
    descriptionEn: 'View unified transactions, timelines, KPIs, and buyer requests',
    descriptionAr: 'عرض التعاملات الموحدة والسجل الزمني ومؤشرات الأداء وطلبات المشترين',
  },
  {
    key: 'transactions.manage',
    module: 'transactions',
    labelEn: 'Manage Transactions',
    labelAr: 'إدارة التعاملات',
    descriptionEn: 'Perform audited administrative actions on transactions (hold, release, intervene)',
    descriptionAr: 'تنفيذ إجراءات إدارية موثقة على التعاملات (تعليق، فك تعليق، تدخل إداري)',
    isSensitive: true,
  },
  {
    key: 'transactions.workflow.read',
    module: 'transactions',
    labelEn: 'Read Transaction Workflows',
    labelAr: 'عرض مسارات العمل',
    descriptionEn: 'View domain workflow definitions, versions, steps, and transitions',
    descriptionAr: 'عرض تعريفات وإصدارات وخطوات وانتقالات مسارات العمل للأقسام',
  },
  {
    key: 'transactions.workflow.manage',
    module: 'transactions',
    labelEn: 'Manage & Publish Workflows',
    labelAr: 'إدارة ونشر مسارات العمل',
    descriptionEn: 'Create, edit, preview, and publish versioned domain workflows and status configs',
    descriptionAr: 'إنشاء وتعديل ومعاينة ونشر إصدارات مسارات العمل وإعدادات الحالات',
    isSensitive: true,
  },
  {
    key: 'transactions.policy.manage',
    module: 'transactions',
    labelEn: 'Manage Transaction Policies',
    labelAr: 'إدارة سياسات الإلغاء والتعامل',
    descriptionEn: 'Configure versioned cancellation, refund, negotiation, and buyer request policies',
    descriptionAr: 'إدارة سياسات الإلغاء والاسترداد والتفاوض وطلبات المشترين بإصدارات مستقلة',
    isSensitive: true,
  },
  {
    key: 'transactions.payment.read',
    module: 'transactions',
    labelEn: 'Read Transaction Payments',
    labelAr: 'عرض مدفوعات التعاملات',
    descriptionEn: 'View transaction payment attempts, external proofs, and reconciliation status',
    descriptionAr: 'عرض محاولات الدفع وإثباتات الدفع الخارجي وحالة التسوية',
  },
  {
    key: 'transactions.payment.review',
    module: 'transactions',
    labelEn: 'Review External Payment Proofs',
    labelAr: 'مراجعة إثباتات الدفع الخارجي',
    descriptionEn: 'Approve or reject external payment proofs and manage payment methods',
    descriptionAr: 'اعتماد أو رفض إثباتات الدفع الخارجي وإدارة وسائل الدفع',
    isSensitive: true,
  },
  {
    key: 'transactions.refund.manage',
    module: 'transactions',
    labelEn: 'Manage Transaction Refunds',
    labelAr: 'إدارة الاسترداد المالي للتعاملات',
    descriptionEn: 'Approve, reject, and track transaction refunds',
    descriptionAr: 'اعتماد ورفض ومتابعة عمليات الاسترداد المالي للتعاملات',
    isSensitive: true,
  },
  {
    key: 'transactions.dispute.read',
    module: 'transactions',
    labelEn: 'Read Transaction Disputes',
    labelAr: 'عرض نزاعات التعاملات',
    descriptionEn: 'View transaction disputes, evidence, and timelines',
    descriptionAr: 'عرض نزاعات التعاملات والأدلة والسجل الزمني',
  },
  {
    key: 'transactions.dispute.manage',
    module: 'transactions',
    labelEn: 'Manage & Resolve Transaction Disputes',
    labelAr: 'إدارة وحل نزاعات التعاملات',
    descriptionEn: 'Investigate, request evidence, record decisions, and close transaction disputes',
    descriptionAr: 'التحقيق وطلب الأدلة وتسجيل القرارات وإغلاق نزاعات التعاملات',
    isSensitive: true,
  },
  {
    key: 'transactions.agreement.manage',
    module: 'transactions',
    labelEn: 'Manage Agreement Templates & Versions',
    labelAr: 'إدارة قوالب وإصدارات الاتفاقات',
    descriptionEn: 'Manage agreement templates, domain terms, required documents, and amendment policies',
    descriptionAr: 'إدارة قوالب الاتفاقات وشروط الأقسام والمستندات المطلوبة وسياسات التعديل',
    isSensitive: true,
  },
  {
    key: 'transactions.notification.manage',
    module: 'transactions',
    labelEn: 'Manage Transaction Notifications',
    labelAr: 'إدارة إشعارات التعاملات',
    descriptionEn: 'Configure transaction notification templates, channels, and reminder schedules',
    descriptionAr: 'إدارة قوالب وقنوات وتذكيرات إشعارات التعاملات',
  },
  {
    key: 'transactions.settings.manage',
    module: 'transactions',
    labelEn: 'Manage Global Transaction Settings',
    labelAr: 'إدارة الإعدادات العامة لمركز التعاملات',
    descriptionEn: 'Enable/disable Transaction Center, domains, negotiation, and global thresholds',
    descriptionAr: 'تفعيل وتعطيل مركز التعاملات والأقسام والتفاوض والإعدادات العامة',
    isSensitive: true,
  },
];

export const ADMIN_PERMISSIONS = ADMIN_PERMISSION_CATALOG.map(
  (p) => p.key,
) as readonly string[];

export const ADMIN_PERMISSION_SET = new Set<string>(ADMIN_PERMISSIONS);

export interface SeedRoleSpec {
  name: string;
  description: string;
  isSystem: boolean;
  permissions: string[];
}

export const INITIAL_ADMIN_ROLES: SeedRoleSpec[] = [
  {
    name: 'super_admin',
    description:
      'Super Admin — Full platform governance, RBAC, security, and emergency controls',
    isSystem: true,
    permissions: [...ADMIN_PERMISSIONS],
  },
  {
    name: 'platform_admin',
    description:
      'Platform Admin — Operational platform administration without Super Admin RBAC override',
    isSystem: true,
    permissions: [
      'analytics.read',
      'users.read',
      'users.update',
      'users.suspend',
      'users.ban',
      'listings.read',
      'listings.approve',
      'listings.reject',
      'listings.hide',
      'listings.update',
      'listings.delete',
      'ad_placements.read',
      'ad_placements.manage',
      'ad_placements.publish',
      'mobile_config.read',
      'mobile_config.update',
      'mobile_config.publish',
      'categories.read',
      'categories.create',
      'categories.update',
      'categories.delete',
      'reports.read',
      'reports.assign',
      'reports.resolve',
      'verification.read',
      'messaging.complaints.read',
      'messaging.support.resolve',
      'support.tickets.read',
      'orders.read',
      'disputes.read',
      'disputes.manage',
      'support.tickets.create',
      'support.tickets.update',
      'support.tickets.assign',
      'support.tickets.escalate',
      'support.sla.manage',
      'call_center.read',
      'call_center.manage',
      'live_chat.read',
      'live_chat.manage',
      'knowledge_base.read',
      'knowledge_base.manage',
      'notifications.read',
      'notifications.create',
      'notifications.approve',
      'notifications.send',
      'cms.read',
      'cms.manage',
      'admins.read',
      'audit_logs.read',
      'system_health.read',
      'feature_flags.read',
      'settings.read',
      'settings.update',
    ],
  },
  {
    name: 'operations_manager',
    description:
      'Operations Manager — Oversees moderation queues, assignments, categories, and operational SLA',
    isSystem: true,
    permissions: [
      'analytics.read',
      'users.read',
      'users.update',
      'users.suspend',
      'listings.read',
      'listings.approve',
      'listings.reject',
      'listings.hide',
      'categories.read',
      'categories.create',
      'categories.update',
      'reports.read',
      'reports.assign',
      'reports.resolve',
      'verification.read',
      'verification.approve',
      'messaging.complaints.read',
      'messaging.support.resolve',
      'notifications.read',
      'notifications.create',
      'cms.read',
      'audit_logs.read',
      'system_health.read',
      'settings.read',
      'orders.read',
      'orders.hold',
      'orders.cancel',
      'orders.override',
      'payments.read',
      'disputes.read',
      'disputes.manage',
      'shipping.manage',
    ],
  },
  {
    name: 'finance',
    description:
      'Finance — Views orders, reviews payment/transfer proofs, and processes refunds without platform settings access',
    isSystem: true,
    permissions: [
      'analytics.read',
      'orders.read',
      'payments.read',
      'payments.review',
      'payments.refund',
      'disputes.read',
      'audit_logs.read',
    ],
  },
  {
    name: 'content_moderator',
    description:
      'Content Moderator — Reviews listings, handles assigned reports, and enforces listing policy',
    isSystem: true,
    permissions: [
      'analytics.read',
      'users.read',
      'listings.read',
      'listings.approve',
      'listings.reject',
      'listings.hide',
      'categories.read',
      'reports.read',
      'reports.resolve',
      'messaging.complaints.read',
      'audit_logs.read',
    ],
  },
  {
    name: 'verification_officer',
    description:
      'Verification Officer — Reviews KYC & commercial documents and approves/rejects account verification',
    isSystem: true,
    permissions: [
      'analytics.read',
      'users.read',
      'verification.read',
      'verification.review',
      'verification.documents.read',
      'verification.approve',
      'verification.reject',
      'verification.require_changes',
      'verification.suspend',
      'audit_logs.read',
    ],
  },
  {
    name: 'customer_support',
    description:
      'Customer Support — Assists marketplace users, triages messaging complaints, adds internal notes',
    isSystem: true,
    permissions: [
      'analytics.read',
      'users.read',
      'users.update',
      'listings.read',
      'reports.read',
      'reports.assign',
      'verification.read',
      'messaging.complaints.read',
      'chat.oversight.read',
      'messaging.support.resolve',
      'support.tickets.read',
      'orders.read',
      'disputes.read',
      'disputes.manage',
      'support.tickets.create',
      'support.tickets.update',
      'support.tickets.assign',
      'support.tickets.escalate',
      'call_center.read',
      'call_center.manage',
      'live_chat.read',
      'live_chat.manage',
      'knowledge_base.read',
      'notifications.read',
    ],
  },
  {
    name: 'marketing_manager',
    description:
      'Marketing Manager — Manages CMS banners/pages and notification campaigns',
    isSystem: true,
    permissions: [
      'analytics.read',
      'categories.read',
      'listings.read',
      'notifications.read',
      'notifications.create',
      'notifications.send',
      'cms.read',
      'cms.manage',
      'settings.read',
    ],
  },
  {
    name: 'analyst',
    description:
      'Analyst — Read-only access to platform analytics, listings, categories, and exports',
    isSystem: true,
    permissions: [
      'analytics.read',
      'analytics.export',
      'users.read',
      'listings.read',
      'categories.read',
      'reports.read',
      'notifications.read',
      'cms.read',
    ],
  },
  {
    name: 'security_auditor',
    description:
      'Security Auditor — Read-only audit trail, login history, RBAC inspection, and system health review',
    isSystem: true,
    permissions: [
      'analytics.read',
      'users.read',
      'listings.read',
      'reports.read',
      'verification.read',
      'admins.read',
      'roles.read',
      'audit_logs.read',
      'audit_logs.export',
      'system_health.read',
      'feature_flags.read',
      'mobile_config.read',
      'ad_placements.read',
      'settings.read',
    ],
  },
  {
    name: 'advertisement_manager',
    description:
      'Advertisement Manager — Full control over listings moderation, ad placements, promotional ads, and ranking rules',
    isSystem: true,
    permissions: [
      'analytics.read',
      'listings.read',
      'listings.approve',
      'listings.reject',
      'listings.hide',
      'listings.update',
      'ad_placements.read',
      'ad_placements.manage',
      'ad_placements.publish',
      'categories.read',
      'cms.read',
      'cms.manage',
      'reports.read',
      'audit_logs.read',
    ],
  },
  {
    name: 'seller_manager',
    description:
      'Seller Manager — Manages seller onboarding, verification, accounts, and seller performance',
    isSystem: true,
    permissions: [
      'analytics.read',
      'users.read',
      'users.update',
      'users.suspend',
      'listings.read',
      'verification.read',
      'verification.review',
      'verification.documents.read',
      'verification.approve',
      'verification.reject',
      'verification.require_changes',
      'verification.suspend',
      'reports.read',
      'audit_logs.read',
    ],
  },
  {
    name: 'call_center_agent',
    description:
      'Call Center Agent — Handles customer calls, callbacks, ticket creation/replies, and knowledge base lookup without system settings access',
    isSystem: true,
    permissions: [
      'users.read',
      'listings.read',
      'support.tickets.read',
      'support.tickets.create',
      'support.tickets.update',
      'call_center.read',
      'call_center.manage',
      'live_chat.read',
      'live_chat.manage',
      'knowledge_base.read',
    ],
  },
  {
    name: 'technical_support_agent',
    description:
      'Technical Support Agent — Troubleshoots escalated tickets, live chat, and app/listing issues without system configuration access',
    isSystem: true,
    permissions: [
      'users.read',
      'listings.read',
      'reports.read',
      'support.tickets.read',
      'support.tickets.create',
      'support.tickets.update',
      'support.tickets.assign',
      'support.tickets.escalate',
      'live_chat.read',
      'live_chat.manage',
      'knowledge_base.read',
      'knowledge_base.manage',
    ],
  },
];
