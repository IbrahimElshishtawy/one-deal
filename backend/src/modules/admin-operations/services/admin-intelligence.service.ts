import { Injectable, NotFoundException, Optional } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import {
  AudienceInsightsQueryDto,
  IntelligenceTimeframe,
  MarketOverviewQueryDto,
  ProductIntelligenceQueryDto,
} from '../dto/admin-intelligence-query.dto';

const CACHE_TTL_SECONDS = 60;

const PURCHASED_STATUS_DISCLAIMER =
  'PURCHASED is a buyer-selected status and does not independently verify a completed marketplace transaction, order, or payment.';

const LISTING_VIEWER_REACH_DISCLAIMER =
  'listingViewerReach is the sum of per-listing unique viewer counts, not platform-wide unique users (viewer_hash is listing-scoped).';

const CROSS_LISTING_UNAVAILABLE_META = {
  available: false as const,
  reason:
    'viewer_hash in listing_view_events is listing-scoped; platform-wide cross-listing unique users are not tracked.',
};

const AGE_COHORTS_UNAVAILABLE_META = {
  available: false as const,
  reason:
    'Age/date-of-birth is not collected and is never inferred from behavior, images, or indirect signals.',
};

interface DateWindow {
  timeframe: IntelligenceTimeframe;
  days: number;
  fromDate: Date;
  toDate: Date;
  fromDayStr: string;
  toDayStr: string;
}

@Injectable()
export class AdminIntelligenceService {
  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  private resolveWindow(
    timeframe: IntelligenceTimeframe = '30d',
    now: Date = new Date(),
  ): DateWindow {
    const days = timeframe === '7d' ? 7 : timeframe === '90d' ? 90 : 30;
    const toDate = now;
    const toUtcMidnight = Date.UTC(
      now.getUTCFullYear(),
      now.getUTCMonth(),
      now.getUTCDate(),
    );
    const fromUtcMidnight = toUtcMidnight - (days - 1) * 24 * 60 * 60 * 1000;
    const fromDate = new Date(fromUtcMidnight);
    const fromDayStr = fromDate.toISOString().slice(0, 10);
    const toDayStr = new Date(toUtcMidnight).toISOString().slice(0, 10);

    return {
      timeframe,
      days,
      fromDate,
      toDate,
      fromDayStr,
      toDayStr,
    };
  }

  private async cached<T>(key: string, fetcher: () => Promise<T>): Promise<T> {
    if (this.redis) {
      return this.redis.getOrSet<T>(key, CACHE_TTL_SECONDS, fetcher);
    }
    return fetcher();
  }

  private buildInterestBreakdown(
    rows: Array<{ status: string | null; count: number }>,
  ) {
    const stages = {
      INTERESTED: 0,
      REVIEWING: 0,
      CONTACTED: 0,
      SHORTLISTED: 0,
      PURCHASED: 0,
      NOT_INTERESTED: 0,
    };
    let unclassifiedCount = 0;

    for (const r of rows) {
      const cnt = Number(r.count || 0);
      if (r.status === null) {
        unclassifiedCount += cnt;
      } else if (r.status in stages) {
        stages[r.status as keyof typeof stages] += cnt;
      }
    }

    const classifiedCount =
      stages.INTERESTED +
      stages.REVIEWING +
      stages.CONTACTED +
      stages.SHORTLISTED +
      stages.PURCHASED +
      stages.NOT_INTERESTED;
    const totalFavorites = classifiedCount + unclassifiedCount;

    const roundRate = (num: number, den: number) =>
      den > 0 ? Number(((num / den) * 100).toFixed(2)) : null;

    return {
      totalFavorites,
      classifiedCount,
      unclassifiedCount,
      classificationCoveragePct: roundRate(classifiedCount, totalFavorites),
      stages,
      // Explicitly separated, non-overlapping rates (never conflated)
      rates: {
        interestContactRatePct: roundRate(stages.CONTACTED, classifiedCount),
        purchaseIntentRatePct: roundRate(stages.SHORTLISTED, classifiedCount),
        purchasedStatusRatePct: roundRate(stages.PURCHASED, classifiedCount),
      },
      disclaimers: {
        purchasedStatus: PURCHASED_STATUS_DISCLAIMER,
      },
    };
  }

  /**
   * GET /admin/intelligence/market-overview
   */
  async getMarketOverview(query: MarketOverviewQueryDto = {}) {
    const timeframe = query.timeframe ?? '30d';
    const categorySlug = query.categorySlug?.trim() || null;
    const governorate = query.governorate?.trim() || null;
    const cacheKey = `intel:v1:market:${timeframe}:${categorySlug ?? 'all'}:${governorate ?? 'all'}`;

    return this.cached(cacheKey, async () => {
      const win = this.resolveWindow(timeframe);

      const categorySqlFilter = categorySlug
        ? Prisma.sql`AND (c.slug = ${categorySlug} OR pc.slug = ${categorySlug})`
        : Prisma.empty;

      const govSqlFilter = governorate
        ? Prisma.sql`AND (g.name_ar = ${governorate} OR LOWER(g.name_en) = LOWER(${governorate}))`
        : Prisma.empty;

      const [
        kpiRow,
        interestRows,
        popularCategories,
        trendingListings,
        regionalDemand,
        historicalActivity,
      ] = await Promise.all([
        this.prisma.$queryRaw<
          Array<{
            total_favorites: number;
            total_views: number;
            listing_viewer_reach: number;
            comparison_events: number;
            total_phone_reveals: number;
            unique_phone_reveal_pairs: number;
            conversations_started: number;
            conversations_with_first_message: number;
            unique_contact_pairs: number;
          }>
        >(Prisma.sql`
          WITH scoped_listings AS (
            SELECT l.id
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            WHERE l.deleted_at IS NULL
              ${categorySqlFilter}
              ${govSqlFilter}
          ),
          per_listing_views AS (
            SELECT v.listing_id, COUNT(*)::int AS views_cnt, COUNT(DISTINCT v.viewer_hash)::int AS uniq_viewers
            FROM listing_view_events v
            JOIN scoped_listings sl ON sl.id = v.listing_id
            WHERE v.view_day >= ${win.fromDayStr}::date AND v.view_day <= ${win.toDayStr}::date
            GROUP BY v.listing_id
          ),
          reveal_events AS (
            SELECT al.actor_id, al.target_id
            FROM audit_log al
            JOIN scoped_listings sl ON sl.id = al.target_id
            WHERE al.action = 'CONTACT_REVEALED'
              AND al.target_entity = 'Listing'
              AND al.actor_id IS NOT NULL
              AND al.created_at >= ${win.fromDate}
              AND al.created_at <= ${win.toDate}
          ),
          conv_events AS (
            SELECT cv.id, cv.buyer_user_id, cv.listing_id, cv.created_at
            FROM conversations cv
            JOIN scoped_listings sl ON sl.id = cv.listing_id
          ),
          first_buyer_messages AS (
            SELECT
              m.conversation_id,
              MIN(m.sent_at) AS first_buyer_msg_at
            FROM messages m
            JOIN conv_events cv ON cv.id = m.conversation_id
            WHERE m.sender_user_id = cv.buyer_user_id
            GROUP BY m.conversation_id
          ),
          dedup_contacts AS (
            SELECT actor_id AS buyer_id, target_id AS listing_id FROM reveal_events
            UNION
            SELECT buyer_user_id AS buyer_id, listing_id FROM conv_events
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          )
          SELECT
            (SELECT COUNT(*)::int FROM favorites f JOIN scoped_listings sl ON sl.id = f.listing_id WHERE f.created_at >= ${win.fromDate} AND f.created_at <= ${win.toDate}) AS total_favorites,
            (SELECT COALESCE(SUM(views_cnt), 0)::int FROM per_listing_views) AS total_views,
            (SELECT COALESCE(SUM(uniq_viewers), 0)::int FROM per_listing_views) AS listing_viewer_reach,
            (SELECT COUNT(*)::int FROM listing_comparison_events ce JOIN scoped_listings sl ON sl.id = ce.listing_id WHERE ce.compared_day >= ${win.fromDayStr}::date AND ce.compared_day <= ${win.toDayStr}::date) AS comparison_events,
            (SELECT COUNT(*)::int FROM reveal_events) AS total_phone_reveals,
            (SELECT COUNT(DISTINCT (actor_id, target_id))::int FROM reveal_events) AS unique_phone_reveal_pairs,
            (SELECT COUNT(*)::int FROM conv_events WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}) AS conversations_started,
            (SELECT COUNT(*)::int FROM first_buyer_messages WHERE first_buyer_msg_at >= ${win.fromDate} AND first_buyer_msg_at <= ${win.toDate}) AS conversations_with_first_message,
            (SELECT COUNT(*)::int FROM dedup_contacts) AS unique_contact_pairs
        `),

        this.prisma.$queryRaw<Array<{ status: string | null; count: number }>>(
          Prisma.sql`
            SELECT f.interest_status::text AS status, COUNT(*)::int AS count
            FROM favorites f
            JOIN listings l ON l.id = f.listing_id
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            WHERE l.deleted_at IS NULL
              AND f.created_at >= ${win.fromDate}
              AND f.created_at <= ${win.toDate}
              ${categorySqlFilter}
              ${govSqlFilter}
            GROUP BY f.interest_status
          `,
        ),

        this.prisma.$queryRaw<
          Array<{
            category_id: string;
            slug: string;
            name_ar: string;
            name_en: string;
            active_listings: number;
            favorites: number;
            views: number;
            listing_viewer_reach: number;
            unique_contacts: number;
          }>
        >(Prisma.sql`
          WITH listing_root AS (
            SELECT
              l.id AS listing_id,
              COALESCE(pc.id, c.id) AS root_id,
              COALESCE(pc.slug, c.slug) AS root_slug,
              COALESCE(pc.name_ar, c.name_ar) AS root_name_ar,
              COALESCE(pc.name_en, c.name_en) AS root_name_en,
              (l.publication_status = 'published' AND l.moderation_status = 'approved' AND l.availability_status = 'available') AS is_active
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            WHERE l.deleted_at IS NULL
              ${categorySqlFilter}
              ${govSqlFilter}
          ),
          v_agg AS (
            SELECT listing_id, COUNT(*)::int AS views, COUNT(DISTINCT viewer_hash)::int AS uniq_viewers
            FROM listing_view_events
            WHERE view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          f_agg AS (
            SELECT listing_id, COUNT(*)::int AS favs
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY listing_id
          ),
          c_dedup AS (
            SELECT actor_id AS buyer_id, target_id AS listing_id
            FROM audit_log
            WHERE action = 'CONTACT_REVEALED' AND target_entity = 'Listing' AND actor_id IS NOT NULL
              AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            UNION
            SELECT buyer_user_id AS buyer_id, listing_id
            FROM conversations
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          ),
          c_agg AS (
            SELECT listing_id, COUNT(*)::int AS contacts
            FROM c_dedup
            GROUP BY listing_id
          )
          SELECT
            lr.root_id AS category_id,
            lr.root_slug AS slug,
            lr.root_name_ar AS name_ar,
            lr.root_name_en AS name_en,
            COUNT(*) FILTER (WHERE lr.is_active)::int AS active_listings,
            COALESCE(SUM(f.favs), 0)::int AS favorites,
            COALESCE(SUM(v.views), 0)::int AS views,
            COALESCE(SUM(v.uniq_viewers), 0)::int AS listing_viewer_reach,
            COALESCE(SUM(c.contacts), 0)::int AS unique_contacts
          FROM listing_root lr
          LEFT JOIN v_agg v ON v.listing_id = lr.listing_id
          LEFT JOIN f_agg f ON f.listing_id = lr.listing_id
          LEFT JOIN c_agg c ON c.listing_id = lr.listing_id
          GROUP BY lr.root_id, lr.root_slug, lr.root_name_ar, lr.root_name_en
          ORDER BY (COALESCE(SUM(c.contacts), 0) * 5 + COALESCE(SUM(f.favs), 0) * 3 + COALESCE(SUM(v.uniq_viewers), 0)) DESC, active_listings DESC
          LIMIT 12
        `),

        this.prisma.$queryRaw<
          Array<{
            listing_id: string;
            title: string;
            price: number;
            currency: string;
            category_slug: string;
            category_name_ar: string;
            category_name_en: string;
            governorate_ar: string;
            governorate_en: string;
            views: number;
            unique_viewers: number;
            favorites: number;
            comparisons: number;
            unique_contacts: number;
            score: number;
          }>
        >(Prisma.sql`
          WITH scoped AS (
            SELECT
              l.id,
              l.title,
              l.price::float8 AS price,
              l.currency,
              COALESCE(pc.slug, c.slug) AS category_slug,
              COALESCE(pc.name_ar, c.name_ar) AS category_name_ar,
              COALESCE(pc.name_en, c.name_en) AS category_name_en,
              g.name_ar AS governorate_ar,
              g.name_en AS governorate_en
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            WHERE l.deleted_at IS NULL
              AND l.publication_status = 'published'
              AND l.moderation_status = 'approved'
              ${categorySqlFilter}
              ${govSqlFilter}
          ),
          v_agg AS (
            SELECT listing_id, COUNT(*)::int AS views, COUNT(DISTINCT viewer_hash)::int AS unique_viewers
            FROM listing_view_events
            WHERE view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          f_agg AS (
            SELECT listing_id, COUNT(*)::int AS favorites
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY listing_id
          ),
          comp_agg AS (
            SELECT listing_id, COUNT(*)::int AS comparisons
            FROM listing_comparison_events
            WHERE compared_day >= ${win.fromDayStr}::date AND compared_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          c_dedup AS (
            SELECT actor_id AS buyer_id, target_id AS listing_id
            FROM audit_log
            WHERE action = 'CONTACT_REVEALED' AND target_entity = 'Listing' AND actor_id IS NOT NULL
              AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            UNION
            SELECT buyer_user_id AS buyer_id, listing_id
            FROM conversations
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          ),
          c_agg AS (
            SELECT listing_id, COUNT(*)::int AS unique_contacts
            FROM c_dedup
            GROUP BY listing_id
          )
          SELECT
            s.id AS listing_id,
            s.title,
            s.price,
            s.currency,
            s.category_slug,
            s.category_name_ar,
            s.category_name_en,
            s.governorate_ar,
            s.governorate_en,
            COALESCE(v.views, 0)::int AS views,
            COALESCE(v.unique_viewers, 0)::int AS unique_viewers,
            COALESCE(f.favorites, 0)::int AS favorites,
            COALESCE(comp.comparisons, 0)::int AS comparisons,
            COALESCE(c.unique_contacts, 0)::int AS unique_contacts,
            (
              COALESCE(c.unique_contacts, 0) * 5 +
              COALESCE(f.favorites, 0) * 3 +
              COALESCE(comp.comparisons, 0) * 2 +
              COALESCE(v.unique_viewers, 0)
            )::int AS score
          FROM scoped s
          LEFT JOIN v_agg v ON v.listing_id = s.id
          LEFT JOIN f_agg f ON f.listing_id = s.id
          LEFT JOIN comp_agg comp ON comp.listing_id = s.id
          LEFT JOIN c_agg c ON c.listing_id = s.id
          WHERE (
            COALESCE(v.views, 0) + COALESCE(f.favorites, 0) + COALESCE(comp.comparisons, 0) + COALESCE(c.unique_contacts, 0)
          ) > 0
          ORDER BY score DESC, unique_contacts DESC, favorites DESC, unique_viewers DESC
          LIMIT 10
        `),

        this.prisma.$queryRaw<
          Array<{
            governorate_id: number;
            name_ar: string;
            name_en: string;
            active_listings: number;
            favorites: number;
            views: number;
            unique_contacts: number;
          }>
        >(Prisma.sql`
          WITH listing_geo AS (
            SELECT
              l.id AS listing_id,
              g.id AS governorate_id,
              g.name_ar,
              g.name_en,
              (l.publication_status = 'published' AND l.moderation_status = 'approved' AND l.availability_status = 'available') AS is_active
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            WHERE l.deleted_at IS NULL
              ${categorySqlFilter}
              ${govSqlFilter}
          ),
          v_agg AS (
            SELECT listing_id, COUNT(*)::int AS views
            FROM listing_view_events
            WHERE view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          f_agg AS (
            SELECT listing_id, COUNT(*)::int AS favorites
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY listing_id
          ),
          c_dedup AS (
            SELECT actor_id AS buyer_id, target_id AS listing_id
            FROM audit_log
            WHERE action = 'CONTACT_REVEALED' AND target_entity = 'Listing' AND actor_id IS NOT NULL
              AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            UNION
            SELECT buyer_user_id AS buyer_id, listing_id
            FROM conversations
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          ),
          c_agg AS (
            SELECT listing_id, COUNT(*)::int AS contacts
            FROM c_dedup
            GROUP BY listing_id
          )
          SELECT
            lg.governorate_id,
            lg.name_ar,
            lg.name_en,
            COUNT(*) FILTER (WHERE lg.is_active)::int AS active_listings,
            COALESCE(SUM(f.favorites), 0)::int AS favorites,
            COALESCE(SUM(v.views), 0)::int AS views,
            COALESCE(SUM(c.contacts), 0)::int AS unique_contacts
          FROM listing_geo lg
          LEFT JOIN v_agg v ON v.listing_id = lg.listing_id
          LEFT JOIN f_agg f ON f.listing_id = lg.listing_id
          LEFT JOIN c_agg c ON c.listing_id = lg.listing_id
          GROUP BY lg.governorate_id, lg.name_ar, lg.name_en
          ORDER BY (COALESCE(SUM(c.contacts), 0) * 5 + COALESCE(SUM(f.favorites), 0) * 3 + COALESCE(SUM(v.views), 0)) DESC, active_listings DESC
          LIMIT 15
        `),

        this.prisma.$queryRaw<
          Array<{
            day: string;
            views: number;
            favorites: number;
            comparisons: number;
            contacts: number;
          }>
        >(Prisma.sql`
          WITH days AS (
            SELECT generate_series(${win.fromDayStr}::date, ${win.toDayStr}::date, '1 day'::interval)::date AS day
          ),
          scoped_listings AS (
            SELECT l.id
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            WHERE l.deleted_at IS NULL
              ${categorySqlFilter}
              ${govSqlFilter}
          ),
          v_daily AS (
            SELECT v.view_day AS day, COUNT(*)::int AS cnt
            FROM listing_view_events v
            JOIN scoped_listings sl ON sl.id = v.listing_id
            WHERE v.view_day >= ${win.fromDayStr}::date AND v.view_day <= ${win.toDayStr}::date
            GROUP BY v.view_day
          ),
          f_daily AS (
            SELECT (f.created_at AT TIME ZONE 'UTC')::date AS day, COUNT(*)::int AS cnt
            FROM favorites f
            JOIN scoped_listings sl ON sl.id = f.listing_id
            WHERE f.created_at >= ${win.fromDate} AND f.created_at <= ${win.toDate}
            GROUP BY 1
          ),
          comp_daily AS (
            SELECT ce.compared_day AS day, COUNT(*)::int AS cnt
            FROM listing_comparison_events ce
            JOIN scoped_listings sl ON sl.id = ce.listing_id
            WHERE ce.compared_day >= ${win.fromDayStr}::date AND ce.compared_day <= ${win.toDayStr}::date
            GROUP BY ce.compared_day
          ),
          c_dedup_daily AS (
            SELECT (al.created_at AT TIME ZONE 'UTC')::date AS day, al.actor_id AS buyer_id, al.target_id AS listing_id
            FROM audit_log al
            JOIN scoped_listings sl ON sl.id = al.target_id
            WHERE al.action = 'CONTACT_REVEALED' AND al.target_entity = 'Listing' AND al.actor_id IS NOT NULL
              AND al.created_at >= ${win.fromDate} AND al.created_at <= ${win.toDate}
            UNION
            SELECT (cv.created_at AT TIME ZONE 'UTC')::date AS day, cv.buyer_user_id AS buyer_id, cv.listing_id
            FROM conversations cv
            JOIN scoped_listings sl ON sl.id = cv.listing_id
            WHERE cv.created_at >= ${win.fromDate} AND cv.created_at <= ${win.toDate}
          ),
          c_daily AS (
            SELECT day, COUNT(*)::int AS cnt
            FROM c_dedup_daily
            GROUP BY day
          )
          SELECT
            to_char(d.day, 'YYYY-MM-DD') AS day,
            COALESCE(v.cnt, 0)::int AS views,
            COALESCE(f.cnt, 0)::int AS favorites,
            COALESCE(comp.cnt, 0)::int AS comparisons,
            COALESCE(c.cnt, 0)::int AS contacts
          FROM days d
          LEFT JOIN v_daily v ON v.day = d.day
          LEFT JOIN f_daily f ON f.day = d.day
          LEFT JOIN comp_daily comp ON comp.day = d.day
          LEFT JOIN c_daily c ON c.day = d.day
          ORDER BY d.day ASC
        `),
      ]);

      const k = kpiRow[0] ?? {
        total_favorites: 0,
        total_views: 0,
        listing_viewer_reach: 0,
        comparison_events: 0,
        total_phone_reveals: 0,
        unique_phone_reveal_pairs: 0,
        conversations_started: 0,
        conversations_with_first_message: 0,
        unique_contact_pairs: 0,
      };

      const perListingContactRatePct =
        k.listing_viewer_reach > 0
          ? Number(
              ((k.unique_contact_pairs / k.listing_viewer_reach) * 100).toFixed(2),
            )
          : null;

      return {
        timeframe: win.timeframe,
        window: {
          from: win.fromDate.toISOString(),
          to: win.toDate.toISOString(),
          days: win.days,
        },
        kpis: {
          totalFavorites: k.total_favorites,
          totalViews: k.total_views,
          listingViewerReach: k.listing_viewer_reach,
          comparisonEvents: k.comparison_events,
          contacts: {
            totalPhoneReveals: k.total_phone_reveals,
            uniquePhoneRevealPairs: k.unique_phone_reveal_pairs,
            conversationsStarted: k.conversations_started,
            conversationsWithFirstMessage: k.conversations_with_first_message,
            uniqueContactPairs: k.unique_contact_pairs,
            perListingContactRatePct,
          },
        },
        interestConversion: this.buildInterestBreakdown(interestRows),
        popularCategories: popularCategories.map((c) => ({
          categoryId: c.category_id,
          slug: c.slug,
          nameAr: c.name_ar,
          nameEn: c.name_en,
          activeListings: c.active_listings,
          favorites: c.favorites,
          views: c.views,
          listingViewerReach: c.listing_viewer_reach,
          uniqueContacts: c.unique_contacts,
        })),
        trendingListings: trendingListings.map((t) => ({
          listingId: t.listing_id,
          title: t.title,
          price: t.price,
          currency: t.currency,
          categorySlug: t.category_slug,
          categoryNameAr: t.category_name_ar,
          categoryNameEn: t.category_name_en,
          governorateAr: t.governorate_ar,
          governorateEn: t.governorate_en,
          views: t.views,
          uniqueViewers: t.unique_viewers,
          favorites: t.favorites,
          comparisons: t.comparisons,
          uniqueContacts: t.unique_contacts,
          score: t.score,
        })),
        regionalDemand: regionalDemand.map((r) => ({
          governorateId: r.governorate_id,
          nameAr: r.name_ar,
          nameEn: r.name_en,
          activeListings: r.active_listings,
          favorites: r.favorites,
          views: r.views,
          uniqueContacts: r.unique_contacts,
        })),
        historicalActivity,
        metricAvailability: {
          crossListingUniqueViewers: CROSS_LISTING_UNAVAILABLE_META,
          listingViewerReachNote: LISTING_VIEWER_REACH_DISCLAIMER,
          purchasedStatusNote: PURCHASED_STATUS_DISCLAIMER,
          regionalDemandNote:
            'Regional demand reflects demand for listings located in each governorate (viewer GPS/IP geolocation is not tracked).',
        },
      };
    });
  }

  /**
   * GET /admin/intelligence/products
   */
  async getProductsIntelligence(query: ProductIntelligenceQueryDto = {}) {
    const timeframe = query.timeframe ?? '30d';
    const categorySlug = query.categorySlug?.trim() || null;
    const search = query.search?.trim() || null;
    const sortBy = query.sortBy ?? 'score';
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const offset = (page - 1) * limit;

    const cacheKey = search
      ? null
      : `intel:v1:products:${timeframe}:${categorySlug ?? 'all'}:${sortBy}:${page}:${limit}`;

    const fetcher = async () => {
      const win = this.resolveWindow(timeframe);

      const categorySqlFilter = categorySlug
        ? Prisma.sql`AND (c.slug = ${categorySlug} OR pc.slug = ${categorySlug})`
        : Prisma.empty;
      const searchSqlFilter = search
        ? Prisma.sql`AND l.title ILIKE ${'%' + search + '%'}`
        : Prisma.empty;

      const orderSql =
        sortBy === 'views'
          ? Prisma.sql`ORDER BY views DESC, unique_viewers DESC`
          : sortBy === 'favorites'
            ? Prisma.sql`ORDER BY favorites DESC, score DESC`
            : sortBy === 'contacts'
              ? Prisma.sql`ORDER BY unique_contacts DESC, score DESC`
              : sortBy === 'comparisons'
                ? Prisma.sql`ORDER BY comparisons DESC, score DESC`
                : Prisma.sql`ORDER BY score DESC, unique_contacts DESC, favorites DESC, unique_viewers DESC`;

      const [countRows, items] = await Promise.all([
        this.prisma.$queryRaw<Array<{ total: number }>>(Prisma.sql`
          SELECT COUNT(*)::int AS total
          FROM listings l
          JOIN categories c ON c.id = l.category_id
          LEFT JOIN categories pc ON pc.id = c.parent_id
          WHERE l.deleted_at IS NULL
            AND l.publication_status = 'published'
            AND l.moderation_status = 'approved'
            ${categorySqlFilter}
            ${searchSqlFilter}
        `),
        this.prisma.$queryRaw<
          Array<{
            listing_id: string;
            title: string;
            price: number;
            currency: string;
            availability_status: string;
            category_slug: string;
            category_name_ar: string;
            category_name_en: string;
            governorate_ar: string;
            governorate_en: string;
            city_ar: string;
            city_en: string;
            seller_name: string;
            views: number;
            unique_viewers: number;
            favorites: number;
            comparisons: number;
            unique_contacts: number;
            score: number;
          }>
        >(Prisma.sql`
          WITH scoped AS (
            SELECT
              l.id,
              l.title,
              l.price::float8 AS price,
              l.currency,
              l.availability_status,
              COALESCE(pc.slug, c.slug) AS category_slug,
              COALESCE(pc.name_ar, c.name_ar) AS category_name_ar,
              COALESCE(pc.name_en, c.name_en) AS category_name_en,
              g.name_ar AS governorate_ar,
              g.name_en AS governorate_en,
              ci.name_ar AS city_ar,
              ci.name_en AS city_en,
              acc.display_name AS seller_name
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            JOIN accounts acc ON acc.id = l.account_id
            WHERE l.deleted_at IS NULL
              AND l.publication_status = 'published'
              AND l.moderation_status = 'approved'
              ${categorySqlFilter}
              ${searchSqlFilter}
          ),
          v_agg AS (
            SELECT listing_id, COUNT(*)::int AS views, COUNT(DISTINCT viewer_hash)::int AS unique_viewers
            FROM listing_view_events
            WHERE view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          f_agg AS (
            SELECT listing_id, COUNT(*)::int AS favorites
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY listing_id
          ),
          comp_agg AS (
            SELECT listing_id, COUNT(*)::int AS comparisons
            FROM listing_comparison_events
            WHERE compared_day >= ${win.fromDayStr}::date AND compared_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          c_dedup AS (
            SELECT actor_id AS buyer_id, target_id AS listing_id
            FROM audit_log
            WHERE action = 'CONTACT_REVEALED' AND target_entity = 'Listing' AND actor_id IS NOT NULL
              AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            UNION
            SELECT buyer_user_id AS buyer_id, listing_id
            FROM conversations
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          ),
          c_agg AS (
            SELECT listing_id, COUNT(*)::int AS unique_contacts
            FROM c_dedup
            GROUP BY listing_id
          )
          SELECT
            s.id AS listing_id,
            s.title,
            s.price,
            s.currency,
            s.availability_status,
            s.category_slug,
            s.category_name_ar,
            s.category_name_en,
            s.governorate_ar,
            s.governorate_en,
            s.city_ar,
            s.city_en,
            s.seller_name,
            COALESCE(v.views, 0)::int AS views,
            COALESCE(v.unique_viewers, 0)::int AS unique_viewers,
            COALESCE(f.favorites, 0)::int AS favorites,
            COALESCE(comp.comparisons, 0)::int AS comparisons,
            COALESCE(c.unique_contacts, 0)::int AS unique_contacts,
            (
              COALESCE(c.unique_contacts, 0) * 5 +
              COALESCE(f.favorites, 0) * 3 +
              COALESCE(comp.comparisons, 0) * 2 +
              COALESCE(v.unique_viewers, 0)
            )::int AS score
          FROM scoped s
          LEFT JOIN v_agg v ON v.listing_id = s.id
          LEFT JOIN f_agg f ON f.listing_id = s.id
          LEFT JOIN comp_agg comp ON comp.listing_id = s.id
          LEFT JOIN c_agg c ON c.listing_id = s.id
          ${orderSql}
          LIMIT ${limit} OFFSET ${offset}
        `),
      ]);

      const total = countRows[0]?.total ?? 0;

      return {
        timeframe: win.timeframe,
        window: {
          from: win.fromDate.toISOString(),
          to: win.toDate.toISOString(),
          days: win.days,
        },
        data: items.map((item) => ({
          listingId: item.listing_id,
          title: item.title,
          price: item.price,
          currency: item.currency,
          availabilityStatus: item.availability_status,
          categorySlug: item.category_slug,
          categoryNameAr: item.category_name_ar,
          categoryNameEn: item.category_name_en,
          governorateAr: item.governorate_ar,
          governorateEn: item.governorate_en,
          cityAr: item.city_ar,
          cityEn: item.city_en,
          sellerName: item.seller_name,
          views: item.views,
          uniqueViewers: item.unique_viewers,
          favorites: item.favorites,
          comparisons: item.comparisons,
          uniqueContacts: item.unique_contacts,
          contactRatePct:
            item.unique_viewers > 0
              ? Number(
                  ((item.unique_contacts / item.unique_viewers) * 100).toFixed(2),
                )
              : null,
          score: item.score,
        })),
        meta: {
          total,
          page,
          limit,
          totalPages: total === 0 ? 0 : Math.ceil(total / limit),
        },
      };
    };

    return cacheKey ? this.cached(cacheKey, fetcher) : fetcher();
  }

  /**
   * GET /admin/intelligence/products/:listingId
   */
  async getProductDetailIntelligence(
    listingId: string,
    timeframe: IntelligenceTimeframe = '30d',
  ) {
    const cacheKey = `intel:v1:product:${listingId}:${timeframe}`;
    return this.cached(cacheKey, async () => {
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        title: true,
        price: true,
        currency: true,
        availabilityStatus: true,
        publicationStatus: true,
        deletedAt: true,
        createdAt: true,
        category: {
          select: {
            id: true,
            slug: true,
            nameAr: true,
            nameEn: true,
            parent: {
              select: { id: true, slug: true, nameAr: true, nameEn: true },
            },
          },
        },
        area: {
          select: {
            nameAr: true,
            nameEn: true,
            city: {
              select: {
                nameAr: true,
                nameEn: true,
                governorate: {
                  select: { id: true, nameAr: true, nameEn: true },
                },
              },
            },
          },
        },
        account: {
          select: { id: true, displayName: true, accountType: true },
        },
      },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }

    const win = this.resolveWindow(timeframe);
    const rootCat = listing.category.parent ?? listing.category;

    const [metricsRows, interestRows, dailySeries, categoryRankRows] =
      await Promise.all([
        this.prisma.$queryRaw<
          Array<{
            views: number;
            unique_viewers: number;
            favorites: number;
            comparisons: number;
            unique_comparison_sets: number;
            total_phone_reveals: number;
            unique_phone_reveal_pairs: number;
            conversations_started: number;
            conversations_with_first_message: number;
            unique_contact_pairs: number;
          }>
        >(Prisma.sql`
          WITH reveal_events AS (
            SELECT actor_id, target_id
            FROM audit_log
            WHERE action = 'CONTACT_REVEALED'
              AND target_entity = 'Listing'
              AND target_id = ${listingId}::uuid
              AND actor_id IS NOT NULL
              AND created_at >= ${win.fromDate}
              AND created_at <= ${win.toDate}
          ),
          conv_all AS (
            SELECT id, buyer_user_id, created_at
            FROM conversations
            WHERE listing_id = ${listingId}::uuid
          ),
          first_buyer_msgs AS (
            SELECT m.conversation_id, MIN(m.sent_at) AS first_buyer_msg_at
            FROM messages m
            JOIN conv_all c ON c.id = m.conversation_id
            WHERE m.sender_user_id = c.buyer_user_id
            GROUP BY m.conversation_id
          ),
          dedup_contacts AS (
            SELECT actor_id AS buyer_id FROM reveal_events
            UNION
            SELECT buyer_user_id AS buyer_id FROM conv_all
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          )
          SELECT
            (SELECT COUNT(*)::int FROM listing_view_events WHERE listing_id = ${listingId}::uuid AND view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date) AS views,
            (SELECT COUNT(DISTINCT viewer_hash)::int FROM listing_view_events WHERE listing_id = ${listingId}::uuid AND view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date) AS unique_viewers,
            (SELECT COUNT(*)::int FROM favorites WHERE listing_id = ${listingId}::uuid AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}) AS favorites,
            (SELECT COUNT(*)::int FROM listing_comparison_events WHERE listing_id = ${listingId}::uuid AND compared_day >= ${win.fromDayStr}::date AND compared_day <= ${win.toDayStr}::date) AS comparisons,
            (SELECT COUNT(DISTINCT comparison_key)::int FROM listing_comparison_events WHERE listing_id = ${listingId}::uuid AND compared_day >= ${win.fromDayStr}::date AND compared_day <= ${win.toDayStr}::date) AS unique_comparison_sets,
            (SELECT COUNT(*)::int FROM reveal_events) AS total_phone_reveals,
            (SELECT COUNT(DISTINCT actor_id)::int FROM reveal_events) AS unique_phone_reveal_pairs,
            (SELECT COUNT(*)::int FROM conv_all WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}) AS conversations_started,
            (SELECT COUNT(*)::int FROM first_buyer_msgs WHERE first_buyer_msg_at >= ${win.fromDate} AND first_buyer_msg_at <= ${win.toDate}) AS conversations_with_first_message,
            (SELECT COUNT(*)::int FROM dedup_contacts) AS unique_contact_pairs
        `),

        this.prisma.$queryRaw<Array<{ status: string | null; count: number }>>(
          Prisma.sql`
            SELECT interest_status::text AS status, COUNT(*)::int AS count
            FROM favorites
            WHERE listing_id = ${listingId}::uuid
            GROUP BY interest_status
          `,
        ),

        this.prisma.$queryRaw<
          Array<{
            day: string;
            views: number;
            favorites: number;
            comparisons: number;
            contacts: number;
          }>
        >(Prisma.sql`
          WITH days AS (
            SELECT generate_series(${win.fromDayStr}::date, ${win.toDayStr}::date, '1 day'::interval)::date AS day
          ),
          v_daily AS (
            SELECT view_day AS day, COUNT(*)::int AS cnt
            FROM listing_view_events
            WHERE listing_id = ${listingId}::uuid AND view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY view_day
          ),
          f_daily AS (
            SELECT (created_at AT TIME ZONE 'UTC')::date AS day, COUNT(*)::int AS cnt
            FROM favorites
            WHERE listing_id = ${listingId}::uuid AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY 1
          ),
          comp_daily AS (
            SELECT compared_day AS day, COUNT(*)::int AS cnt
            FROM listing_comparison_events
            WHERE listing_id = ${listingId}::uuid AND compared_day >= ${win.fromDayStr}::date AND compared_day <= ${win.toDayStr}::date
            GROUP BY compared_day
          ),
          c_daily_dedup AS (
            SELECT (created_at AT TIME ZONE 'UTC')::date AS day, actor_id AS buyer_id
            FROM audit_log
            WHERE action = 'CONTACT_REVEALED' AND target_entity = 'Listing' AND target_id = ${listingId}::uuid AND actor_id IS NOT NULL
              AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            UNION
            SELECT (created_at AT TIME ZONE 'UTC')::date AS day, buyer_user_id AS buyer_id
            FROM conversations
            WHERE listing_id = ${listingId}::uuid AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          ),
          c_daily AS (
            SELECT day, COUNT(*)::int AS cnt FROM c_daily_dedup GROUP BY day
          )
          SELECT
            to_char(d.day, 'YYYY-MM-DD') AS day,
            COALESCE(v.cnt, 0)::int AS views,
            COALESCE(f.cnt, 0)::int AS favorites,
            COALESCE(comp.cnt, 0)::int AS comparisons,
            COALESCE(c.cnt, 0)::int AS contacts
          FROM days d
          LEFT JOIN v_daily v ON v.day = d.day
          LEFT JOIN f_daily f ON f.day = d.day
          LEFT JOIN comp_daily comp ON comp.day = d.day
          LEFT JOIN c_daily c ON c.day = d.day
          ORDER BY d.day ASC
        `),

        this.prisma.$queryRaw<
          Array<{ rank_in_category: number; total_in_category: number }>
        >(Prisma.sql`
          WITH cat_listings AS (
            SELECT l.id
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            WHERE l.deleted_at IS NULL
              AND l.publication_status = 'published'
              AND l.moderation_status = 'approved'
              AND (c.id = ${rootCat.id}::uuid OR pc.id = ${rootCat.id}::uuid)
          ),
          v_agg AS (
            SELECT listing_id, COUNT(DISTINCT viewer_hash)::int AS uniq_viewers
            FROM listing_view_events
            WHERE view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          f_agg AS (
            SELECT listing_id, COUNT(*)::int AS favs
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY listing_id
          ),
          comp_agg AS (
            SELECT listing_id, COUNT(*)::int AS comps
            FROM listing_comparison_events
            WHERE compared_day >= ${win.fromDayStr}::date AND compared_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          scored AS (
            SELECT
              cl.id,
              (
                COALESCE(v.uniq_viewers, 0)
                + COALESCE(f.favs, 0) * 3
                + COALESCE(comp.comps, 0) * 2
              )::int AS score
            FROM cat_listings cl
            LEFT JOIN v_agg v ON v.listing_id = cl.id
            LEFT JOIN f_agg f ON f.listing_id = cl.id
            LEFT JOIN comp_agg comp ON comp.listing_id = cl.id
          ),
          ranked AS (
            SELECT id, RANK() OVER (ORDER BY score DESC)::int AS rnk, COUNT(*) OVER ()::int AS total_cnt
            FROM scored
          )
          SELECT rnk AS rank_in_category, total_cnt AS total_in_category
          FROM ranked
          WHERE id = ${listingId}::uuid
        `),
      ]);

    const m = metricsRows[0] ?? {
      views: 0,
      unique_viewers: 0,
      favorites: 0,
      comparisons: 0,
      unique_comparison_sets: 0,
      total_phone_reveals: 0,
      unique_phone_reveal_pairs: 0,
      conversations_started: 0,
      conversations_with_first_message: 0,
      unique_contact_pairs: 0,
    };

    return {
      timeframe: win.timeframe,
      window: {
        from: win.fromDate.toISOString(),
        to: win.toDate.toISOString(),
        days: win.days,
      },
      listing: {
        id: listing.id,
        title: listing.title,
        price: Number(listing.price),
        currency: listing.currency,
        availabilityStatus: listing.availabilityStatus,
        category: rootCat,
        governorateAr: listing.area.city.governorate.nameAr,
        governorateEn: listing.area.city.governorate.nameEn,
        cityAr: listing.area.city.nameAr,
        cityEn: listing.area.city.nameEn,
        sellerName: listing.account.displayName,
        createdAt: listing.createdAt,
      },
      metrics: {
        views: m.views,
        uniqueViewers: m.unique_viewers,
        favorites: m.favorites,
        comparisons: m.comparisons,
        uniqueComparisonSets: m.unique_comparison_sets,
        contacts: {
          totalPhoneReveals: m.total_phone_reveals,
          uniquePhoneRevealPairs: m.unique_phone_reveal_pairs,
          conversationsStarted: m.conversations_started,
          conversationsWithFirstMessage: m.conversations_with_first_message,
          uniqueContactPairs: m.unique_contact_pairs,
          contactRatePct:
            m.unique_viewers > 0
              ? Number(
                  ((m.unique_contact_pairs / m.unique_viewers) * 100).toFixed(2),
                )
              : null,
        },
        categoryRank: categoryRankRows[0]?.rank_in_category ?? null,
        categoryTotalListings: categoryRankRows[0]?.total_in_category ?? 0,
      },
      interestConversion: this.buildInterestBreakdown(interestRows),
      historicalPerformance: dailySeries,
      regionalDemand: {
        available: false,
        reason:
          'Viewer-side geolocation is not tracked; listing is located in ' +
          listing.area.city.governorate.nameEn +
          '.',
        listingGovernorate: {
          nameAr: listing.area.city.governorate.nameAr,
          nameEn: listing.area.city.governorate.nameEn,
        },
      },
    };
    });
  }

  /**
   * GET /admin/intelligence/audience
   * Privacy-safe aggregated audience insights only (zero PII, zero private notes,
   * explicit available: false for ageCohorts).
   */
  async getAudienceInsights(query: AudienceInsightsQueryDto = {}) {
    const timeframe = query.timeframe ?? '30d';
    const categorySlug = query.categorySlug?.trim() || null;
    const cacheKey = `intel:v1:audience:${timeframe}:${categorySlug ?? 'all'}`;

    return this.cached(cacheKey, async () => {
      const win = this.resolveWindow(timeframe);
      const categorySqlFilter = categorySlug
        ? Prisma.sql`AND (c.slug = ${categorySlug} OR pc.slug = ${categorySlug})`
        : Prisma.empty;

      const [
        overviewRows,
        regionalDistribution,
        categoryInterests,
        languageDistribution,
        deviceDistribution,
        interestRows,
      ] = await Promise.all([
        this.prisma.$queryRaw<
          Array<{
            active_savers: number;
            active_inquirers: number;
            total_active_users: number;
            total_favorites: number;
          }>
        >(Prisma.sql`
          SELECT
            (SELECT COUNT(DISTINCT f.user_id)::int FROM favorites f WHERE f.created_at >= ${win.fromDate} AND f.created_at <= ${win.toDate}) AS active_savers,
            (SELECT COUNT(DISTINCT cv.buyer_user_id)::int FROM conversations cv WHERE cv.created_at >= ${win.fromDate} AND cv.created_at <= ${win.toDate}) AS active_inquirers,
            (SELECT COUNT(DISTINCT s.user_id)::int FROM user_sessions s WHERE s.created_at >= ${win.fromDate} AND s.created_at <= ${win.toDate}) AS total_active_users,
            (SELECT COUNT(*)::int FROM favorites f WHERE f.created_at >= ${win.fromDate} AND f.created_at <= ${win.toDate}) AS total_favorites
        `),

        this.prisma.$queryRaw<
          Array<{
            governorate_id: number;
            name_ar: string;
            name_en: string;
            favorites: number;
            views: number;
            unique_contacts: number;
          }>
        >(Prisma.sql`
          WITH listing_geo AS (
            SELECT l.id AS listing_id, g.id AS governorate_id, g.name_ar, g.name_en
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            JOIN areas a ON a.id = l.area_id
            JOIN cities ci ON ci.id = a.city_id
            JOIN governorates g ON g.id = ci.governorate_id
            WHERE l.deleted_at IS NULL
              ${categorySqlFilter}
          ),
          v_agg AS (
            SELECT listing_id, COUNT(*)::int AS views
            FROM listing_view_events
            WHERE view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          ),
          f_agg AS (
            SELECT listing_id, COUNT(*)::int AS favorites
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY listing_id
          ),
          c_dedup AS (
            SELECT actor_id AS buyer_id, target_id AS listing_id
            FROM audit_log
            WHERE action = 'CONTACT_REVEALED' AND target_entity = 'Listing' AND actor_id IS NOT NULL
              AND created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            UNION
            SELECT buyer_user_id AS buyer_id, listing_id
            FROM conversations
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
          ),
          c_agg AS (
            SELECT listing_id, COUNT(*)::int AS contacts
            FROM c_dedup
            GROUP BY listing_id
          )
          SELECT
            lg.governorate_id,
            lg.name_ar,
            lg.name_en,
            COALESCE(SUM(f.favorites), 0)::int AS favorites,
            COALESCE(SUM(v.views), 0)::int AS views,
            COALESCE(SUM(c.contacts), 0)::int AS unique_contacts
          FROM listing_geo lg
          LEFT JOIN v_agg v ON v.listing_id = lg.listing_id
          LEFT JOIN f_agg f ON f.listing_id = lg.listing_id
          LEFT JOIN c_agg c ON c.listing_id = lg.listing_id
          GROUP BY lg.governorate_id, lg.name_ar, lg.name_en
          HAVING (COALESCE(SUM(f.favorites), 0) + COALESCE(SUM(v.views), 0) + COALESCE(SUM(c.contacts), 0)) > 0
          ORDER BY favorites DESC, views DESC
          LIMIT 15
        `),

        this.prisma.$queryRaw<
          Array<{
            category_id: string;
            slug: string;
            name_ar: string;
            name_en: string;
            favorites: number;
            unique_savers: number;
            views: number;
          }>
        >(Prisma.sql`
          WITH listing_cat AS (
            SELECT
              l.id AS listing_id,
              COALESCE(pc.id, c.id) AS root_id,
              COALESCE(pc.slug, c.slug) AS root_slug,
              COALESCE(pc.name_ar, c.name_ar) AS root_name_ar,
              COALESCE(pc.name_en, c.name_en) AS root_name_en
            FROM listings l
            JOIN categories c ON c.id = l.category_id
            LEFT JOIN categories pc ON pc.id = c.parent_id
            WHERE l.deleted_at IS NULL
              ${categorySqlFilter}
          ),
          f_agg AS (
            SELECT listing_id, COUNT(*)::int AS favs, COUNT(DISTINCT user_id)::int AS savers
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY listing_id
          ),
          v_agg AS (
            SELECT listing_id, COUNT(*)::int AS views
            FROM listing_view_events
            WHERE view_day >= ${win.fromDayStr}::date AND view_day <= ${win.toDayStr}::date
            GROUP BY listing_id
          )
          SELECT
            lc.root_id AS category_id,
            lc.root_slug AS slug,
            lc.root_name_ar AS name_ar,
            lc.root_name_en AS name_en,
            COALESCE(SUM(f.favs), 0)::int AS favorites,
            COALESCE(SUM(f.savers), 0)::int AS unique_savers,
            COALESCE(SUM(v.views), 0)::int AS views
          FROM listing_cat lc
          LEFT JOIN f_agg f ON f.listing_id = lc.listing_id
          LEFT JOIN v_agg v ON v.listing_id = lc.listing_id
          GROUP BY lc.root_id, lc.root_slug, lc.root_name_ar, lc.root_name_en
          ORDER BY favorites DESC, views DESC
          LIMIT 12
        `),

        this.prisma.$queryRaw<Array<{ language: string; count: number }>>(
          Prisma.sql`
            SELECT COALESCE(preferred_language, 'ar') AS language, COUNT(*)::int AS count
            FROM users
            WHERE deleted_at IS NULL AND is_active = true
            GROUP BY COALESCE(preferred_language, 'ar')
            ORDER BY count DESC
          `,
        ),

        this.prisma.$queryRaw<Array<{ platform: string; count: number }>>(
          Prisma.sql`
            SELECT platform, COUNT(*)::int AS count
            FROM user_devices
            GROUP BY platform
            ORDER BY count DESC
          `,
        ),

        this.prisma.$queryRaw<Array<{ status: string | null; count: number }>>(
          Prisma.sql`
            SELECT interest_status::text AS status, COUNT(*)::int AS count
            FROM favorites
            WHERE created_at >= ${win.fromDate} AND created_at <= ${win.toDate}
            GROUP BY interest_status
          `,
        ),
      ]);

      const ov = overviewRows[0] ?? {
        active_savers: 0,
        active_inquirers: 0,
        total_active_users: 0,
        total_favorites: 0,
      };

      return {
        timeframe: win.timeframe,
        window: {
          from: win.fromDate.toISOString(),
          to: win.toDate.toISOString(),
          days: win.days,
        },
        kpis: {
          activeSavers: ov.active_savers,
          activeInquirers: ov.active_inquirers,
          totalActiveUsers: ov.total_active_users,
          totalFavorites: ov.total_favorites,
        },
        regionalDistribution: regionalDistribution.map((r) => ({
          governorateId: r.governorate_id,
          nameAr: r.name_ar,
          nameEn: r.name_en,
          favorites: r.favorites,
          views: r.views,
          uniqueContacts: r.unique_contacts,
        })),
        categoryInterests: categoryInterests.map((c) => ({
          categoryId: c.category_id,
          slug: c.slug,
          nameAr: c.name_ar,
          nameEn: c.name_en,
          favorites: c.favorites,
          uniqueSavers: c.unique_savers,
          views: c.views,
        })),
        languageDistribution,
        deviceDistribution: {
          available: deviceDistribution.length > 0,
          items: deviceDistribution,
          note:
            deviceDistribution.length === 0
              ? 'No device registrations recorded in user_devices yet.'
              : undefined,
        },
        interestDistribution: this.buildInterestBreakdown(interestRows),
        ageCohorts: AGE_COHORTS_UNAVAILABLE_META,
        privacyGuardrails: {
          aggregatedOnly: true,
          privateNotesExcluded: true,
          crossListingUniqueViewers: CROSS_LISTING_UNAVAILABLE_META,
        },
      };
    });
  }
}
