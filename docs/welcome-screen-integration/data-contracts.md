# Welcome Screen Integration — Data Contracts

All three layers (Backend DTOs, Admin Dashboard TypeScript types, Flutter Dart entities) adhere strictly to these field names and types.

## 1. Component Types (`WelcomeComponentType`)

| Enum Value | Purpose | Typical `contentConfig` Keys |
| --- | --- | --- |
| `HEADER` | Brand header, logo, optional language/skip action | `showLogo`, `showSkip`, `skipTarget`, `badgeTextAr`, `badgeTextEn` |
| `HERO_BANNER` | Full/framed hero visual with headline, subtitle, CTA | `imageFit`, `overlayColor`, `overlayOpacity`, `alignment` |
| `ANNOUNCEMENT` | Dismissible or persistent app announcement strip | `severity` (`info\|promo\|warning`), `icon`, `dismissible` |
| `PROMO_CARDS` | Horizontal or grid promotional highlight cards | `layout` (`carousel\|grid\|list`), `cards: [{ titleAr, titleEn, subtitleAr, subtitleEn, imageUrl, navigationTarget }]` |
| `CATEGORIES_PREVIEW` | Quick preview chips/tiles of marketplace categories | `maxItems`, `layout` (`chips\|grid`), `items: [{ slug, labelAr, labelEn, icon }]` |
| `FEATURED_ITEMS` | Featured products/services teaser cards | `layout` (`horizontal\|grid`), `items: [{ id, titleAr, titleEn, priceLabel, imageUrl, route }]` |
| `CTA_BUTTONS` | Primary/secondary/guest action buttons (Login, Register, Guest) | `showLogin`, `loginLabelAr`, `loginLabelEn`, `showRegister`, `registerLabelAr`, `registerLabelEn`, `showGuest`, `guestLabelAr`, `guestLabelEn` |
| `FOOTER` | Legal links, social media links, contact info, copyright | `copyrightAr`, `copyrightEn`, `contactEmail`, `contactPhone`, `socialLinks: [{ platform, url }]`, `legalLinks: [{ labelAr, labelEn, route }]` |
| `CUSTOM_SECTION` | Flexible rich content block with optional media and CTA | `badgeAr`, `badgeEn`, `bulletsAr: string[]`, `bulletsEn: string[]` |

## 2. Shared Component Payload (`WelcomeComponentDto`)

```json
{
  "id": "uuid",
  "stableKey": "hero-banner-main",
  "type": "HERO_BANNER",
  "sortOrder": 1,
  "isEnabled": true,
  "isVisible": true,
  "titleAr": "مرحباً بك في ديل ون",
  "titleEn": "Welcome to Deal One",
  "subtitleAr": "اكتشف أفضل العروض",
  "subtitleEn": "Discover the best deals",
  "bodyAr": null,
  "bodyEn": null,
  "ctaLabelAr": "ابدأ الآن",
  "ctaLabelEn": "Get Started",
  "navigationTarget": "/sign-up",
  "navigationType": "route",
  "styleConfig": {
    "backgroundColor": "#0B1B34",
    "textColor": "#FFFFFF",
    "accentColor": "#4285F4",
    "borderRadius": 16,
    "paddingVertical": 20
  },
  "contentConfig": {},
  "startsAt": null,
  "endsAt": null,
  "revision": 1,
  "media": [
    {
      "id": "uuid",
      "slot": "primary",
      "url": "/uploads/cms/welcome/2026-12/abc.webp",
      "storageKey": "cms/welcome/2026-12/abc.webp",
      "altAr": "بانر ترحيبي",
      "altEn": "Welcome Banner",
      "contentType": "image/webp",
      "sizeBytes": 124500,
      "sortOrder": 0
    }
  ],
  "updatedAt": "2026-12-14T17:30:00.000Z"
}
```

## 3. Public Screen Response (`GET /api/v1/welcome-screen`)

Wrapped by `TransformInterceptor` in `{ "success": true, "data": ... }`:

```json
{
  "screenId": "uuid",
  "slug": "default",
  "tenantId": null,
  "version": 3,
  "etag": "a1b2c3d4e5f6...",
  "publishedAt": "2026-12-14T17:30:00.000Z",
  "components": [ /* WelcomeComponentDto[] — published, enabled, visible, in-schedule only */ ]
}
```

## 4. Navigation & Media Validation Rules

- `navigationType`: `'route' | 'url' | 'action' | 'none'`.
- If `navigationType === 'route'`: `navigationTarget` MUST start with `/` and match safe path characters (`^\/[a-zA-Z0-9/_?=&%-]*$`).
- If `navigationType === 'url'`: `navigationTarget` MUST start with `https://` (rejects `javascript:`, `data:`, `file:`, etc.).
- Media URLs: MUST start with `https://`, `http://`, or `/uploads/`.
- Hex colors in `styleConfig`: MUST match `^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$`.
- Unknown component types on Flutter: parsed as `WelcomeComponentType.unknown` and skipped safely without throwing.
