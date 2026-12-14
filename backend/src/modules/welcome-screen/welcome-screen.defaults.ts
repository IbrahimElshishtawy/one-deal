import { WelcomeComponentType } from '@prisma/client';

export interface DefaultWelcomeComponentSeed {
  stableKey: string;
  type: WelcomeComponentType;
  sortOrder: number;
  isEnabled: boolean;
  isVisible: boolean;
  titleAr: string | null;
  titleEn: string | null;
  subtitleAr: string | null;
  subtitleEn: string | null;
  bodyAr: string | null;
  bodyEn: string | null;
  ctaLabelAr: string | null;
  ctaLabelEn: string | null;
  navigationTarget: string | null;
  navigationType: string;
  styleConfig: Record<string, unknown>;
  contentConfig: Record<string, unknown>;
  media: Array<{
    slot: string;
    url: string;
    altAr: string;
    altEn: string;
    sortOrder: number;
  }>;
}

export const DEFAULT_WELCOME_COMPONENTS: DefaultWelcomeComponentSeed[] = [
  {
    stableKey: 'welcome-header',
    type: WelcomeComponentType.HEADER,
    sortOrder: 0,
    isEnabled: true,
    isVisible: true,
    titleAr: 'ديل ون',
    titleEn: 'Deal One',
    subtitleAr: 'سوقك الشامل في مصر',
    subtitleEn: 'Your All-in-One Marketplace',
    bodyAr: null,
    bodyEn: null,
    ctaLabelAr: 'تخطي',
    ctaLabelEn: 'Skip',
    navigationTarget: '/',
    navigationType: 'route',
    styleConfig: {
      backgroundColor: '#0A1628',
      textColor: '#FFFFFF',
      accentColor: '#4285F4',
    },
    contentConfig: {
      showLogo: true,
      showSkip: true,
      skipTarget: '/',
      badgeTextAr: 'موثّق',
      badgeTextEn: 'Verified',
    },
    media: [],
  },
  {
    stableKey: 'welcome-hero-banner',
    type: WelcomeComponentType.HERO_BANNER,
    sortOrder: 1,
    isEnabled: true,
    isVisible: true,
    titleAr: 'عقارات، سيارات، وخدمات موثّقة في مكان واحد',
    titleEn: 'Verified Real Estate, Cars & Services in One Place',
    subtitleAr:
      'اكتشف آلاف العروض الحصرية وتواصل مباشرة مع البائعين المعتمدين بكل أمان وسهولة.',
    subtitleEn:
      'Explore thousands of exclusive offers and connect directly with verified sellers safely.',
    bodyAr: null,
    bodyEn: null,
    ctaLabelAr: 'استكشف العروض',
    ctaLabelEn: 'Explore Offers',
    navigationTarget: '/',
    navigationType: 'route',
    styleConfig: {
      backgroundColor: '#0B1B34',
      textColor: '#FFFFFF',
      accentColor: '#4285F4',
      overlayColor: '#0B1B34',
      overlayOpacity: 0.56,
      borderRadius: 20,
    },
    contentConfig: {
      imageFit: 'cover',
      alignment: 'center',
      height: 240,
      badgeTextAr: 'جديد في ديل ون',
      badgeTextEn: 'New on Deal One',
    },
    media: [
      {
        slot: 'primary',
        url: 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=1200&q=80',
        altAr: 'بانر ديل ون الترحيبي',
        altEn: 'Deal One Welcome Hero Banner',
        sortOrder: 0,
      },
    ],
  },
  {
    stableKey: 'welcome-announcement',
    type: WelcomeComponentType.ANNOUNCEMENT,
    sortOrder: 2,
    isEnabled: true,
    isVisible: true,
    titleAr: 'معاينات مباشرة وتواصل فوري بدون وسطاء',
    titleEn: 'Direct Viewings & Instant Seller Chat',
    subtitleAr: 'احجز معاينتك أو اطلب عرض سعر خلال دقائق.',
    subtitleEn: 'Book a viewing or request an instant quote in minutes.',
    bodyAr: null,
    bodyEn: null,
    ctaLabelAr: null,
    ctaLabelEn: null,
    navigationTarget: null,
    navigationType: 'none',
    styleConfig: {
      backgroundColor: '#132744',
      textColor: '#E2ECFF',
      accentColor: '#38BDF8',
      borderRadius: 14,
    },
    contentConfig: {
      severity: 'promo',
      icon: 'sparkles',
      dismissible: true,
    },
    media: [],
  },
  {
    stableKey: 'welcome-categories-preview',
    type: WelcomeComponentType.CATEGORIES_PREVIEW,
    sortOrder: 3,
    isEnabled: true,
    isVisible: true,
    titleAr: 'تصفح الأقسام الرئيسية',
    titleEn: 'Explore Top Categories',
    subtitleAr: 'اختر القسم الذي يهمك للبدء فوراً',
    subtitleEn: 'Pick a category to jump right in',
    bodyAr: null,
    bodyEn: null,
    ctaLabelAr: 'عرض الكل',
    ctaLabelEn: 'View All',
    navigationTarget: '/',
    navigationType: 'route',
    styleConfig: {
      borderRadius: 14,
    },
    contentConfig: {
      layout: 'chips',
      maxItems: 6,
      items: [
        { slug: 'real-estate', labelAr: 'عقارات', labelEn: 'Real Estate', icon: 'home', route: '/' },
        { slug: 'cars', labelAr: 'سيارات', labelEn: 'Cars', icon: 'car', route: '/' },
        { slug: 'finishing', labelAr: 'تشطيبات', labelEn: 'Finishing', icon: 'build', route: '/' },
        { slug: 'appliances', labelAr: 'أجهزة منزلية', labelEn: 'Appliances', icon: 'devices', route: '/' },
      ],
    },
    media: [],
  },
  {
    stableKey: 'welcome-cta-buttons',
    type: WelcomeComponentType.CTA_BUTTONS,
    sortOrder: 4,
    isEnabled: true,
    isVisible: true,
    titleAr: 'ابدأ رحلتك مع ديل ون',
    titleEn: 'Start Your Deal One Journey',
    subtitleAr: 'أنشئ حساباً جديداً أو تصفح كزائر فوراً',
    subtitleEn: 'Create an account or browse as a guest right away',
    bodyAr: null,
    bodyEn: null,
    ctaLabelAr: 'إنشاء حساب',
    ctaLabelEn: 'Create Account',
    navigationTarget: '/sign-up',
    navigationType: 'route',
    styleConfig: {
      accentColor: '#4285F4',
      borderRadius: 12,
    },
    contentConfig: {
      showRegister: true,
      registerLabelAr: 'إنشاء حساب جديد',
      registerLabelEn: 'Create Account',
      registerRoute: '/sign-up',
      showLogin: true,
      loginLabelAr: 'تسجيل الدخول',
      loginLabelEn: 'Sign In',
      loginRoute: '/login',
      showGuest: true,
      guestLabelAr: 'تصفح كزائر',
      guestLabelEn: 'Browse as Guest',
      guestRoute: '/',
    },
    media: [],
  },
  {
    stableKey: 'welcome-footer',
    type: WelcomeComponentType.FOOTER,
    sortOrder: 5,
    isEnabled: true,
    isVisible: true,
    titleAr: null,
    titleEn: null,
    subtitleAr: null,
    subtitleEn: null,
    bodyAr: null,
    bodyEn: null,
    ctaLabelAr: null,
    ctaLabelEn: null,
    navigationTarget: null,
    navigationType: 'none',
    styleConfig: {
      textColor: '#94A3B8',
    },
    contentConfig: {
      copyrightAr: '© ديل ون — جميع الحقوق محفوظة',
      copyrightEn: '© Deal One — All rights reserved',
      contactEmail: 'support@dealone.eg',
      contactPhone: '+20 100 000 0000',
      legalLinks: [
        { labelAr: 'الشروط والأحكام', labelEn: 'Terms', route: '/terms' },
        { labelAr: 'سياسة الخصوصية', labelEn: 'Privacy', route: '/privacy' },
      ],
      socialLinks: [],
    },
    media: [],
  },
];
