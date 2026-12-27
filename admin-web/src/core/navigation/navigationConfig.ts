import type { LucideIcon } from 'lucide-react';
import {
  Activity,
  BarChart3,
  Bell,
  BookOpen,
  Briefcase,
  CalendarClock,
  FileText,
  Flag,
  FolderTree,
  Headphones,
  History,
  Image as ImageIcon,
  KeyRound,
  Layers,
  LayoutDashboard,
  LayoutGrid,
  Lock,
  Mail,
  Megaphone,
  MessageCircle,
  MessageSquareText,
  MessageSquareWarning,
  Navigation,
  PackageSearch,
  Palette,
  PhoneCall,
  QrCode,
  Settings,
  Shield,
  ShieldCheck,
  ShoppingBag,
  Sliders,
  Smartphone,
  Sparkles,
  UserCog,
  Users,
  Users2,
  Zap,
} from 'lucide-react';

export interface NavItemConfig {
  id: string;
  to: string;
  labelAr: string;
  labelEn: string;
  icon: LucideIcon;
  permission?: string;
  anyOfPermissions?: string[];
  exact?: boolean;
}

export interface NavGroupConfig {
  id: string;
  labelAr: string;
  labelEn: string;
  defaultExpanded?: boolean;
  items: NavItemConfig[];
}

export const SIDEBAR_NAVIGATION: NavGroupConfig[] = [
  {
    id: 'dashboard',
    labelAr: 'لوحة التحكم',
    labelEn: 'Dashboard',
    defaultExpanded: true,
    items: [
      {
        id: 'overview',
        to: '/',
        labelAr: 'نظرة عامة',
        labelEn: 'Overview',
        icon: LayoutDashboard,
        permission: 'analytics.read',
        exact: true,
      },
      {
        id: 'system-health',
        to: '/system-health',
        labelAr: 'صحة النظام',
        labelEn: 'System Health',
        icon: Activity,
        permission: 'system_health.read',
      },
    ],
  },
  {
    id: 'intelligence',
    labelAr: 'ذكاء ديل ون',
    labelEn: 'Deal One Intelligence',
    defaultExpanded: true,
    items: [
      {
        id: 'intel-market-overview',
        to: '/intelligence',
        labelAr: 'نظرة عامة على السوق',
        labelEn: 'Market Overview',
        icon: BarChart3,
        permission: 'analytics.read',
        exact: true,
      },
      {
        id: 'intel-products',
        to: '/intelligence/products',
        labelAr: 'ذكاء المنتجات',
        labelEn: 'Product Intelligence',
        icon: PackageSearch,
        permission: 'analytics.read',
      },
      {
        id: 'intel-audience',
        to: '/intelligence/audience',
        labelAr: 'رؤى الجمهور',
        labelEn: 'Audience Insights',
        icon: Users2,
        permission: 'analytics.read',
      },
      {
        id: 'intel-commercial',
        to: '/intelligence/commercial',
        labelAr: 'العمليات التجارية',
        labelEn: 'Commercial Operations',
        icon: Briefcase,
        permission: 'analytics.read',
      },
    ],
  },
  {
    id: 'mobileApp',
    labelAr: 'إدارة تطبيق الموبايل',
    labelEn: 'Mobile App Management',
    defaultExpanded: true,
    items: [
      {
        id: 'welcome-screen',
        to: '/welcome-screen',
        labelAr: 'الشاشة الترحيبية',
        labelEn: 'Welcome Screen',
        icon: Sparkles,
        permission: 'mobile_config.read',
      },
      {
        id: 'home-builder',
        to: '/home-builder',
        labelAr: 'منشئ الصفحة الرئيسية',
        labelEn: 'Home Screen Builder',
        icon: Layers,
        permission: 'mobile_config.read',
      },
      {
        id: 'home-shortcuts',
        to: '/home-shortcuts',
        labelAr: 'الاختصارات السريعة',
        labelEn: 'Home Shortcuts',
        icon: LayoutGrid,
        permission: 'mobile_config.read',
      },
      {
        id: 'home-banners',
        to: '/home-banners',
        labelAr: 'البانرات الترويجية',
        labelEn: 'Promotional Banners',
        icon: ImageIcon,
        permission: 'mobile_config.read',
      },
      {
        id: 'onboarding-cms',
        to: '/onboarding-cms',
        labelAr: 'شاشات الترحيب',
        labelEn: 'Onboarding Screens',
        icon: Sparkles,
        permission: 'mobile_config.read',
      },
      {
        id: 'navigation',
        to: '/navigation',
        labelAr: 'شريط التنقل',
        labelEn: 'Navigation Bar',
        icon: Navigation,
        permission: 'mobile_config.read',
      },
      {
        id: 'navigation-experience',
        to: '/navigation-experience',
        labelAr: 'إدارة التنقل وتجربة التطبيق',
        labelEn: 'Navigation & Experience',
        icon: Navigation,
        permission: 'navigation.view',
      },
      {
        id: 'mobile-app',
        to: '/mobile-app',
        labelAr: 'مظهر التطبيق والتحكم',
        labelEn: 'App Appearance & Control',
        icon: Palette,
        permission: 'mobile_config.read',
      },
      {
        id: 'native-branding',
        to: '/native-branding',
        labelAr: 'الهوية الأصلية وSplash',
        labelEn: 'Native Branding & Splash',
        icon: Smartphone,
        permission: 'mobile_config.read',
      },
      {
        id: 'config-history',
        to: '/config-history',
        labelAr: 'سجل الإصدارات',
        labelEn: 'Configuration History',
        icon: History,
        permission: 'mobile_config.read',
      },
      {
        id: 'app-updates',
        to: '/app-updates',
        labelAr: 'تحديثات التطبيق',
        labelEn: 'App Updates',
        icon: Smartphone,
        permission: 'settings.read',
      },
      {
        id: 'ota-updates',
        to: '/ota-updates',
        labelAr: 'التحديثات الفورية OTA',
        labelEn: 'Instant OTA Updates',
        icon: Zap,
        permission: 'settings.read',
      },
      {
        id: 'feature-flags',
        to: '/feature-flags',
        labelAr: 'أعلام الميزات والإعدادات',
        labelEn: 'Feature Flags & Controls',
        icon: Flag,
        permission: 'feature_flags.read',
      },
    ],
  },
  {
    id: 'marketplace',
    labelAr: 'السوق والمحتوى والإعلانات',
    labelEn: 'Marketplace, Content & Ads',
    defaultExpanded: true,
    items: [
      {
        id: 'categories',
        to: '/categories',
        labelAr: 'الأقسام والخصائص',
        labelEn: 'Categories & Attributes',
        icon: FolderTree,
        permission: 'categories.read',
      },
      {
        id: 'automotive-ops',
        to: '/automotive-ops',
        labelAr: 'السيارات والخدمات وإعدادات الإعلانات',
        labelEn: 'Automotive, Services & Config',
        icon: Sliders,
        anyOfPermissions: [
          'automotive.emergency.read',
          'automotive.maintenance.read',
          'automotive.sellers.read',
          'services.featured.read',
          'listings.details_config.read',
        ],
      },
      {
        id: 'filters',
        to: '/filters',
        labelAr: 'إدارة الفلاتر',
        labelEn: 'Filter Management',
        icon: Sliders,
        permission: 'categories.read',
      },
      {
        id: 'listings',
        to: '/listings',
        labelAr: 'إدارة الإعلانات',
        labelEn: 'Listings Management',
        icon: ShoppingBag,
        permission: 'listings.read',
      },
      {
        id: 'commerce-operations',
        to: '/commerce-operations',
        labelAr: 'عمليات التجارة والمعاملات',
        labelEn: 'Commerce Operations',
        icon: ShoppingBag,
        permission: 'orders.read',
      },
      {
        id: 'electronics-decor',
        to: '/electronics-decor',
        labelAr: 'إدارة الأجهزة والديكور',
        labelEn: 'Electronics & Home Decor',
        icon: ShoppingBag,
        permission: 'settings.read',
      },
      {
        id: 'property-operations',
        to: '/property-operations',
        labelAr: 'عمليات العقارات (Property Ops)',
        labelEn: 'Property Operations',
        icon: ShoppingBag,
        permission: 'listings.read',
      },
      {
        id: 'real-estate-operations',
        to: '/real-estate-operations',
        labelAr: 'عمليات العقارات',
        labelEn: 'Real Estate Operations',
        icon: ShoppingBag,
        permission: 'orders.read',
      },
      {
        id: 'orders',
        to: '/orders',
        labelAr: 'الطلبات والمدفوعات',
        labelEn: 'Orders & Payments',
        icon: ShoppingBag,
        permission: 'orders.read',
      },
      {
        id: 'ad-placements',
        to: '/ad-placements',
        labelAr: 'مواضع الإعلانات',
        labelEn: 'Ad Placements',
        icon: Megaphone,
        permission: 'ad_placements.read',
      },
      {
        id: 'viewings',
        to: '/viewings',
        labelAr: 'المعاينات الحية',
        labelEn: 'Live Viewings',
        icon: CalendarClock,
        anyOfPermissions: ['viewings.read', 'listings.read'],
      },
      {
        id: 'reports',
        to: '/reports',
        labelAr: 'مركز المراجعة والبلاغات',
        labelEn: 'Moderation & Reports',
        icon: Flag,
        permission: 'reports.read',
      },
      {
        id: 'cms',
        to: '/cms',
        labelAr: 'إدارة المحتوى CMS',
        labelEn: 'CMS Content',
        icon: FileText,
        permission: 'cms.read',
      },
    ],
  },
  {
    id: 'usersSellers',
    labelAr: 'المستخدمون والبائعون',
    labelEn: 'Users & Sellers',
    defaultExpanded: true,
    items: [
      {
        id: 'users',
        to: '/users',
        labelAr: 'المستخدمون والحسابات',
        labelEn: 'Users & Accounts',
        icon: Users,
        permission: 'users.read',
      },
      {
        id: 'verification',
        to: '/verification',
        labelAr: 'البائعون والتوثيق',
        labelEn: 'Sellers & Verification',
        icon: ShieldCheck,
        permission: 'verification.read',
      },
    ],
  },
  {
    id: 'authComms',
    labelAr: 'المصادقة والتواصل',
    labelEn: 'Auth & Communications',
    defaultExpanded: true,
    items: [
      {
        id: 'auth-settings',
        to: '/auth-settings',
        labelAr: 'إعدادات المصادقة والأمان',
        labelEn: 'Auth & Security Settings',
        icon: Lock,
        permission: 'settings.read',
      },
      {
        id: 'otp-channels',
        to: '/otp-channels',
        labelAr: 'قنوات إرسال OTP',
        labelEn: 'OTP Delivery Channels',
        icon: KeyRound,
        permission: 'whatsapp.read',
      },
      {
        id: 'whatsapp',
        to: '/whatsapp',
        labelAr: 'ربط WhatsApp وإدارة QR',
        labelEn: 'WhatsApp Pairing & QR',
        icon: QrCode,
        permission: 'whatsapp.read',
      },
      {
        id: 'sms-settings',
        to: '/sms-settings',
        labelAr: 'إعدادات SMS',
        labelEn: 'SMS Settings',
        icon: MessageSquareText,
        permission: 'settings.read',
      },
      {
        id: 'email-settings',
        to: '/email-settings',
        labelAr: 'إعدادات البريد الإلكتروني',
        labelEn: 'Email Settings',
        icon: Mail,
        permission: 'settings.read',
      },
      {
        id: 'notifications',
        to: '/notifications',
        labelAr: 'إدارة الإشعارات',
        labelEn: 'Notifications Management',
        icon: Bell,
        permission: 'notifications.read',
      },
      {
        id: 'messaging',
        to: '/messaging',
        labelAr: 'شكاوى المحادثات',
        labelEn: 'Messaging Complaints',
        icon: MessageSquareWarning,
        permission: 'messaging.complaints.read',
      },
    ],
  },
  {
    id: 'supportOps',
    labelAr: 'الدعم وخدمة العملاء',
    labelEn: 'Support & Customer Service',
    defaultExpanded: true,
    items: [
      {
        id: 'call-center',
        to: '/call-center',
        labelAr: 'الكول سنتر',
        labelEn: 'Call Center',
        icon: PhoneCall,
        permission: 'call_center.read',
      },
      {
        id: 'support-tickets',
        to: '/support-tickets',
        labelAr: 'الدعم الفني والتذاكر',
        labelEn: 'Support & Tickets',
        icon: Headphones,
        permission: 'support.tickets.read',
      },
      {
        id: 'live-chat',
        to: '/live-chat',
        labelAr: 'المحادثات المباشرة',
        labelEn: 'Live Chat',
        icon: MessageCircle,
        permission: 'live_chat.read',
      },
      {
        id: 'knowledge-base',
        to: '/knowledge-base',
        labelAr: 'قاعدة المعرفة',
        labelEn: 'Knowledge Base',
        icon: BookOpen,
        permission: 'knowledge_base.read',
      },
    ],
  },
  {
    id: 'governance',
    labelAr: 'الإدارة والحوكمة',
    labelEn: 'Administration & Governance',
    defaultExpanded: true,
    items: [
      {
        id: 'analytics',
        to: '/analytics',
        labelAr: 'التقارير والتحليلات',
        labelEn: 'Reports & Analytics',
        icon: BarChart3,
        permission: 'analytics.read',
      },
      {
        id: 'admins',
        to: '/admins',
        labelAr: 'حسابات الإدارة',
        labelEn: 'Admin Accounts',
        icon: UserCog,
        permission: 'admins.read',
      },
      {
        id: 'roles',
        to: '/roles',
        labelAr: 'الأدوار والصلاحيات',
        labelEn: 'Roles & Permissions',
        icon: Shield,
        permission: 'roles.read',
      },
      {
        id: 'audit-logs',
        to: '/audit-logs',
        labelAr: 'سجلات التدقيق',
        labelEn: 'Audit Logs',
        icon: Lock,
        permission: 'audit_logs.read',
      },
      {
        id: 'security',
        to: '/security',
        labelAr: 'الأمان والجلسات',
        labelEn: 'Security & Sessions',
        icon: ShieldCheck,
      },
      {
        id: 'settings',
        to: '/settings',
        labelAr: 'الإعدادات العامة',
        labelEn: 'General Settings',
        icon: Settings,
        permission: 'settings.read',
      },
    ],
  },
];

export function canAccessNavItem(
  item: NavItemConfig,
  hasPermission: (perm: string) => boolean,
  hasAnyPermission: (perms: string[]) => boolean,
): boolean {
  if (item.permission) {
    return hasPermission(item.permission);
  }
  if (item.anyOfPermissions && item.anyOfPermissions.length > 0) {
    return hasAnyPermission(item.anyOfPermissions);
  }
  return true;
}

export function getNavItemLabel(item: NavItemConfig, locale: 'ar' | 'en'): string {
  return locale === 'ar' ? item.labelAr : item.labelEn;
}

export function getNavGroupLabel(group: NavGroupConfig, locale: 'ar' | 'en'): string {
  return locale === 'ar' ? group.labelAr : group.labelEn;
}
