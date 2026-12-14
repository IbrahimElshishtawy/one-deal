import { BadRequestException } from '@nestjs/common';
import { WelcomeComponentType } from '@prisma/client';
import { z } from 'zod';

const HEX_COLOR_REGEX = /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/;
const SAFE_ROUTE_REGEX = /^\/[a-zA-Z0-9/_?=&%-]*$/;

export function validateSafeMediaUrl(url: string): boolean {
  const trimmed = url.trim();
  if (trimmed.startsWith('/uploads/')) {
    return !trimmed.includes('..');
  }
  try {
    const parsed = new URL(trimmed);
    return parsed.protocol === 'https:' || parsed.protocol === 'http:';
  } catch {
    return false;
  }
}

export function validateNavigationTarget(
  navigationType: string | undefined | null,
  navigationTarget: string | undefined | null,
): void {
  const type = (navigationType ?? 'route').trim().toLowerCase();
  const target = navigationTarget?.trim();

  if (!target || type === 'none') {
    return;
  }

  if (type === 'route') {
    if (!SAFE_ROUTE_REGEX.test(target) || target.includes('..')) {
      throw new BadRequestException(
        `Invalid navigationTarget route "${target}". Must start with "/" and contain only safe path characters.`,
      );
    }
    return;
  }

  if (type === 'url') {
    try {
      const parsed = new URL(target);
      if (parsed.protocol !== 'https:') {
        throw new Error('Only https URLs are allowed');
      }
    } catch {
      throw new BadRequestException(
        `Invalid navigationTarget URL "${target}". External links must use https://.`,
      );
    }
    return;
  }

  if (type === 'action') {
    const allowedActions = new Set([
      'login',
      'register',
      'sign_up',
      'guest',
      'skip',
      'next',
      'dismiss',
      'open_support',
    ]);
    if (!allowedActions.has(target)) {
      throw new BadRequestException(
        `Unsupported navigation action "${target}".`,
      );
    }
    return;
  }

  throw new BadRequestException(
    `Unsupported navigationType "${type}". Expected route, url, action, or none.`,
  );
}

const styleConfigSchema = z
  .object({
    backgroundColor: z.string().regex(HEX_COLOR_REGEX).optional(),
    textColor: z.string().regex(HEX_COLOR_REGEX).optional(),
    accentColor: z.string().regex(HEX_COLOR_REGEX).optional(),
    overlayColor: z.string().regex(HEX_COLOR_REGEX).optional(),
    overlayOpacity: z.number().min(0).max(1).optional(),
    borderRadius: z.number().min(0).max(48).optional(),
    paddingVertical: z.number().min(0).max(64).optional(),
    paddingHorizontal: z.number().min(0).max(48).optional(),
    textAlign: z.enum(['start', 'center', 'end']).optional(),
  })
  .strict();

const headerContentSchema = z
  .object({
    showLogo: z.boolean().optional(),
    showSkip: z.boolean().optional(),
    skipTarget: z.string().regex(SAFE_ROUTE_REGEX).optional(),
    badgeTextAr: z.string().max(80).optional(),
    badgeTextEn: z.string().max(80).optional(),
  })
  .passthrough();

const heroBannerContentSchema = z
  .object({
    imageFit: z.enum(['cover', 'contain', 'fill']).optional(),
    alignment: z.enum(['center', 'top', 'bottom']).optional(),
    height: z.number().min(140).max(640).optional(),
    badgeTextAr: z.string().max(80).optional(),
    badgeTextEn: z.string().max(80).optional(),
  })
  .passthrough();

const announcementContentSchema = z
  .object({
    severity: z.enum(['info', 'promo', 'warning']).optional(),
    icon: z.string().max(40).optional(),
    dismissible: z.boolean().optional(),
  })
  .passthrough();

const promoCardItemSchema = z.object({
  id: z.string().max(64).optional(),
  titleAr: z.string().min(1).max(120),
  titleEn: z.string().min(1).max(120),
  subtitleAr: z.string().max(240).optional(),
  subtitleEn: z.string().max(240).optional(),
  imageUrl: z
    .string()
    .max(1000)
    .refine(validateSafeMediaUrl, 'Invalid media URL')
    .optional(),
  navigationTarget: z.string().max(500).optional(),
  badgeAr: z.string().max(40).optional(),
  badgeEn: z.string().max(40).optional(),
});

const promoCardsContentSchema = z
  .object({
    layout: z.enum(['carousel', 'grid', 'list']).optional(),
    cards: z.array(promoCardItemSchema).max(12).optional(),
  })
  .passthrough();

const categoryPreviewItemSchema = z.object({
  slug: z.string().min(1).max(80),
  labelAr: z.string().min(1).max(80),
  labelEn: z.string().min(1).max(80),
  icon: z.string().max(40).optional(),
  route: z.string().regex(SAFE_ROUTE_REGEX).optional(),
});

const categoriesPreviewContentSchema = z
  .object({
    layout: z.enum(['chips', 'grid']).optional(),
    maxItems: z.number().int().min(1).max(16).optional(),
    items: z.array(categoryPreviewItemSchema).max(16).optional(),
  })
  .passthrough();

const featuredItemSchema = z.object({
  id: z.string().min(1).max(80),
  titleAr: z.string().min(1).max(120),
  titleEn: z.string().min(1).max(120),
  priceLabel: z.string().max(60).optional(),
  imageUrl: z
    .string()
    .max(1000)
    .refine(validateSafeMediaUrl, 'Invalid media URL')
    .optional(),
  route: z.string().regex(SAFE_ROUTE_REGEX).optional(),
});

const featuredItemsContentSchema = z
  .object({
    layout: z.enum(['horizontal', 'grid']).optional(),
    items: z.array(featuredItemSchema).max(12).optional(),
  })
  .passthrough();

const ctaButtonsContentSchema = z
  .object({
    showLogin: z.boolean().optional(),
    loginLabelAr: z.string().max(80).optional(),
    loginLabelEn: z.string().max(80).optional(),
    loginRoute: z.string().regex(SAFE_ROUTE_REGEX).optional(),
    showRegister: z.boolean().optional(),
    registerLabelAr: z.string().max(80).optional(),
    registerLabelEn: z.string().max(80).optional(),
    registerRoute: z.string().regex(SAFE_ROUTE_REGEX).optional(),
    showGuest: z.boolean().optional(),
    guestLabelAr: z.string().max(80).optional(),
    guestLabelEn: z.string().max(80).optional(),
    guestRoute: z.string().regex(SAFE_ROUTE_REGEX).optional(),
  })
  .passthrough();

const footerContentSchema = z
  .object({
    copyrightAr: z.string().max(200).optional(),
    copyrightEn: z.string().max(200).optional(),
    contactEmail: z.string().email().max(120).optional().or(z.literal('')),
    contactPhone: z.string().max(40).optional(),
    socialLinks: z
      .array(
        z.object({
          platform: z.string().min(1).max(40),
          url: z.string().url().startsWith('https://').max(500),
        }),
      )
      .max(10)
      .optional(),
    legalLinks: z
      .array(
        z.object({
          labelAr: z.string().min(1).max(80),
          labelEn: z.string().min(1).max(80),
          route: z.string().regex(SAFE_ROUTE_REGEX),
        }),
      )
      .max(6)
      .optional(),
  })
  .passthrough();

const customSectionContentSchema = z
  .object({
    badgeAr: z.string().max(80).optional(),
    badgeEn: z.string().max(80).optional(),
    bulletsAr: z.array(z.string().max(200)).max(10).optional(),
    bulletsEn: z.array(z.string().max(200)).max(10).optional(),
  })
  .passthrough();

const CONTENT_SCHEMA_BY_TYPE: Record<WelcomeComponentType, z.ZodTypeAny> = {
  [WelcomeComponentType.HEADER]: headerContentSchema,
  [WelcomeComponentType.HERO_BANNER]: heroBannerContentSchema,
  [WelcomeComponentType.ANNOUNCEMENT]: announcementContentSchema,
  [WelcomeComponentType.PROMO_CARDS]: promoCardsContentSchema,
  [WelcomeComponentType.CATEGORIES_PREVIEW]: categoriesPreviewContentSchema,
  [WelcomeComponentType.FEATURED_ITEMS]: featuredItemsContentSchema,
  [WelcomeComponentType.CTA_BUTTONS]: ctaButtonsContentSchema,
  [WelcomeComponentType.FOOTER]: footerContentSchema,
  [WelcomeComponentType.CUSTOM_SECTION]: customSectionContentSchema,
};

export function validateComponentStyleConfig(
  styleConfig: Record<string, unknown> | undefined,
): Record<string, unknown> {
  if (!styleConfig) return {};
  const result = styleConfigSchema.safeParse(styleConfig);
  if (!result.success) {
    throw new BadRequestException({
      message: 'Invalid styleConfig for welcome component',
      details: result.error.flatten(),
    });
  }
  return result.data;
}

export function validateComponentContentConfig(
  type: WelcomeComponentType,
  contentConfig: Record<string, unknown> | undefined,
): Record<string, unknown> {
  if (!contentConfig) return {};
  const schema = CONTENT_SCHEMA_BY_TYPE[type];
  const result = schema.safeParse(contentConfig);
  if (!result.success) {
    throw new BadRequestException({
      message: `Invalid contentConfig for component type ${type}`,
      details: result.error.flatten(),
    });
  }
  return result.data as Record<string, unknown>;
}
