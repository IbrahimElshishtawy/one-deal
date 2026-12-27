import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import * as argon2 from 'argon2';
import * as crypto from 'crypto';
import { normalizeArabicText } from '../../src/modules/search/arabic-normalizer';
import { generateAll600StagingListings } from './staging-marketplace-data';

const prisma = new PrismaClient();

const REQUIRED_DB_NAME = 'dealone_staging';
const SEED_NAMESPACE = 'dealone:staging-seed:v1';

const BUYER_SPEC = {
  fullName: 'إبراهيم الششتاوي (مشتري)',
  phone: '+201012732095',
  email: 'ibrahim.buyer@example.com',
  password: process.env.STAGING_BUYER_PASSWORD || 'StagingBuyer@2026!',
};

const SELLER_SPEC = {
  fullName: 'إبراهيم خالد',
  phone: '+201223070571',
  email: 'ibrahim.seller@example.com',
  password: process.env.STAGING_SELLER_PASSWORD || 'StagingSeller@2026!',
  accountSlug: 'ibrahim-01223070571-staging',
  displayName: 'إبراهيم للتجارة والخدمات',
  bio: 'متجر وحساب بائع متعدد الأقسام على Deal One — العقارات، الأجهزة والديكور، الخدمات، مواد البناء، السيارات، والأزياء.',
};

const ALL_SIX_SECTIONS = [
  'real-estate',
  'home-appliances',
  'services',
  'building-materials',
  'cars',
  'fashion',
] as const;

function deterministicUuid(key: string): string {
  const hash = crypto
    .createHash('sha256')
    .update(`${SEED_NAMESPACE}:${key}`)
    .digest('hex');
  return [
    hash.slice(0, 8),
    hash.slice(8, 12),
    `5${hash.slice(13, 16)}`,
    `a${hash.slice(17, 20)}`,
    hash.slice(20, 32),
  ].join('-');
}

function assertStagingDatabaseOnly(): { host: string; dbName: string } {
  const rawUrl = (process.env.DATABASE_URL || '').trim();
  if (!rawUrl) {
    throw new Error('SAFETY BLOCK: DATABASE_URL is not set.');
  }
  const parsed = new URL(rawUrl);
  const host = parsed.hostname.toLowerCase();
  const dbName = parsed.pathname.replace(/^\//, '').toLowerCase();

  const allowRemoteStaging = process.env.ALLOW_REMOTE_STAGING === 'true';
  const forbiddenHosts = ['prod', 'rds.amazonaws.com', 'neon.tech', 'supabase.co'];
  const railwayHosts = ['railway.app', 'rlwy.net', 'railway.internal'];

  if (forbiddenHosts.some((h) => host.includes(h)) || dbName.includes('prod')) {
    throw new Error(
      `SAFETY BLOCK: Refusing to run staging seed on prod host="${host}" db="${dbName}".`,
    );
  }
  if (railwayHosts.some((h) => host.includes(h)) && !allowRemoteStaging) {
    throw new Error(
      `SAFETY BLOCK: Remote Railway host "${host}" requires ALLOW_REMOTE_STAGING=true.`,
    );
  }
  if (!allowRemoteStaging && dbName !== REQUIRED_DB_NAME) {
    throw new Error(
      `SAFETY BLOCK: Local target database is "${dbName}", expected "${REQUIRED_DB_NAME}" ONLY. Aborting.`,
    );
  }
  return { host, dbName };
}

async function main() {
  const startedAt = Date.now();
  const { host, dbName } = assertStagingDatabaseOnly();
  console.log('==============================================================');
  console.log('🌱 Deal One — Staging Test Users & 600 Marketplace Seed');
  console.log(`   DB Target Verified: host=${host}, database=${dbName}`);
  console.log('==============================================================');

  const now = new Date();
  const expiresAt = new Date(now.getTime() + 180 * 24 * 60 * 60 * 1000);

  // 1. Hash passwords using Argon2id (matching backend AuthPasswordService)
  const [buyerPasswordHash, sellerPasswordHash] = await Promise.all([
    argon2.hash(BUYER_SPEC.password, { type: argon2.argon2id }),
    argon2.hash(SELLER_SPEC.password, { type: argon2.argon2id }),
  ]);

  // 2. Upsert Buyer User (BUYER only, ACTIVE & VERIFIED)
  const buyer = await prisma.user.upsert({
    where: { phone: BUYER_SPEC.phone },
    update: {
      fullName: BUYER_SPEC.fullName,
      email: BUYER_SPEC.email,
      passwordHash: buyerPasswordHash,
      isActive: true,
      isPhoneVerified: true,
      isEmailVerified: true,
      moderationStatus: 'active',
      sellerStatus: 'NOT_REQUESTED',
      deletedAt: null,
      isDemo: false,
    },
    create: {
      id: deterministicUuid('user:buyer:ibrahim-khaled'),
      phone: BUYER_SPEC.phone,
      email: BUYER_SPEC.email,
      passwordHash: buyerPasswordHash,
      fullName: BUYER_SPEC.fullName,
      isActive: true,
      isPhoneVerified: true,
      isEmailVerified: true,
      preferredLanguage: 'ar',
      moderationStatus: 'active',
      sellerStatus: 'NOT_REQUESTED',
      isDemo: false,
    },
  });
  console.log(`✅ Buyer ready:  ${buyer.fullName} (${buyer.phone}, ${buyer.email}) id=${buyer.id}`);

  // 3. Upsert Seller User (SELLER, ACTIVE & VERIFIED)
  const seller = await prisma.user.upsert({
    where: { phone: SELLER_SPEC.phone },
    update: {
      fullName: SELLER_SPEC.fullName,
      email: SELLER_SPEC.email,
      passwordHash: sellerPasswordHash,
      isActive: true,
      isPhoneVerified: true,
      isEmailVerified: true,
      moderationStatus: 'active',
      sellerStatus: 'APPROVED',
      sellerApprovedAt: now,
      deletedAt: null,
      isDemo: false,
    },
    create: {
      id: deterministicUuid('user:seller:ibrahim-elshishtawy'),
      phone: SELLER_SPEC.phone,
      email: SELLER_SPEC.email,
      passwordHash: sellerPasswordHash,
      fullName: SELLER_SPEC.fullName,
      isActive: true,
      isPhoneVerified: true,
      isEmailVerified: true,
      preferredLanguage: 'ar',
      moderationStatus: 'active',
      sellerStatus: 'APPROVED',
      sellerApprovedAt: now,
      isDemo: false,
    },
  });
  console.log(`✅ Seller ready: ${seller.fullName} (${seller.phone}, ${seller.email}) id=${seller.id}`);

  // 4. Reuse existing owned Account if present, otherwise upsert Single Multi-Section Seller Account
  const existingOwned = await prisma.account.findFirst({
    where: { ownerUserId: seller.id, deletedAt: null },
    orderBy: { createdAt: 'asc' },
  });

  const sellerAccount = existingOwned
    ? await prisma.account.update({
        where: { id: existingOwned.id },
        data: {
          verificationStatus: 'approved',
          verificationTier: 'BUSINESS_VERIFIED',
          verificationApprovedAt: existingOwned.verificationApprovedAt ?? now,
          isActive: true,
        },
      })
    : await prisma.account.upsert({
        where: { slug: SELLER_SPEC.accountSlug },
        update: {
          ownerUserId: seller.id,
          displayName: SELLER_SPEC.displayName,
          bio: SELLER_SPEC.bio,
          accountType: 'company',
          sellerType: 'BUSINESS',
          verificationStatus: 'approved',
          verificationTier: 'BUSINESS_VERIFIED',
          verificationApprovedAt: now,
          isActive: true,
          deletedAt: null,
          isDemo: false,
        },
        create: {
          id: deterministicUuid('account:seller:01223070571'),
          ownerUserId: seller.id,
          accountType: 'company',
          sellerType: 'BUSINESS',
          displayName: SELLER_SPEC.displayName,
          slug: SELLER_SPEC.accountSlug,
          bio: SELLER_SPEC.bio,
          verificationStatus: 'approved',
          verificationTier: 'BUSINESS_VERIFIED',
          verificationApprovedAt: now,
          isActive: true,
          isDemo: false,
        },
      });

  await prisma.accountMember.upsert({
    where: {
      uq_account_user: {
        accountId: sellerAccount.id,
        userId: seller.id,
      },
    },
    update: { role: 'owner' },
    create: {
      accountId: sellerAccount.id,
      userId: seller.id,
      role: 'owner',
    },
  });

  for (const sectionSlug of ALL_SIX_SECTIONS) {
    await prisma.sellerCategoryPermission.upsert({
      where: {
        uq_seller_account_category: {
          accountId: sellerAccount.id,
          categorySlug: sectionSlug,
        },
      },
      update: {
        status: 'APPROVED',
        reviewedAt: now,
        notes: 'Approved for all 6 staging marketplace sections',
      },
      create: {
        accountId: sellerAccount.id,
        categorySlug: sectionSlug,
        status: 'APPROVED',
        requestedAt: now,
        reviewedAt: now,
        notes: 'Approved for all 6 staging marketplace sections',
      },
    });
  }
  console.log(
    `✅ Seller Account ready: ${sellerAccount.displayName} (id=${sellerAccount.id}) with APPROVED permissions in all 6 sections`,
  );

  // 5. Load active Areas (with city + governorate) and Categories
  const areas = await prisma.area.findMany({
    where: { isActive: true },
    include: {
      city: {
        include: { governorate: true },
      },
    },
    orderBy: { nameEn: 'asc' },
  });
  if (areas.length === 0) {
    throw new Error('No active areas found. Run base geography seed first.');
  }

  const categories = await prisma.category.findMany({
    where: { isActive: true },
    select: { id: true, slug: true, parentId: true },
  });
  const categoryBySlug = new Map(categories.map((c) => [c.slug, c.id]));

  // 6. Generate & Idempotently Upsert 600 Listings + Media in batches
  const specs = generateAll600StagingListings();
  if (specs.length !== 600) {
    throw new Error(`Expected 600 specs, got ${specs.length}`);
  }

  // Validate no duplicate titles
  const uniqueTitles = new Set(specs.map((s) => s.title));
  if (uniqueTitles.size !== 600) {
    throw new Error(`Duplicate titles detected: ${uniqueTitles.size}/600 unique`);
  }

  const sectionCounts: Record<string, number> = {};
  const BATCH_SIZE = 50;

  for (let start = 0; start < specs.length; start += BATCH_SIZE) {
    const batch = specs.slice(start, start + BATCH_SIZE);
    await prisma.$transaction(async (tx) => {
      for (let j = 0; j < batch.length; j++) {
        const idx = start + j;
        const spec = batch[j];
        const categoryId = categoryBySlug.get(spec.categorySlug);
        if (!categoryId) {
          throw new Error(`Missing category slug in DB: "${spec.categorySlug}"`);
        }

        const area = areas[idx % areas.length];
        const listingId = deterministicUuid(`listing:${spec.seedKey}`);
        const createdAt = new Date(now.getTime() - (600 - idx) * 60 * 1000);
        const searchText = normalizeArabicText(
          `${spec.title} ${spec.description} ${area.nameAr} ${area.city.nameAr} ${area.city.governorate.nameAr}`,
        );

        await tx.listing.upsert({
          where: { id: listingId },
          update: {
            accountId: sellerAccount.id,
            categoryId,
            areaId: area.id,
            title: spec.title,
            description: spec.description,
            price: spec.price,
            currency: 'EGP',
            listingKind: spec.listingKind,
            contactChannel: 'in_app',
            moderationStatus: 'approved',
            publicationStatus: 'published',
            availabilityStatus: 'available',
            availableQuantity: spec.availableQuantity,
            country: 'Egypt',
            governorateName: area.city.governorate.nameAr,
            cityName: area.city.nameAr,
            districtName: area.nameAr,
            fullAddress: `${area.nameAr}، ${area.city.nameAr}، ${area.city.governorate.nameAr}`,
            attributes: spec.attributes as any,
            searchNormalizedText: searchText,
            approvedAt: createdAt,
            refreshedAt: createdAt,
            expiresAt,
            isDemo: false,
            deletedAt: null,
          },
          create: {
            id: listingId,
            accountId: sellerAccount.id,
            categoryId,
            areaId: area.id,
            title: spec.title,
            description: spec.description,
            price: spec.price,
            currency: 'EGP',
            listingKind: spec.listingKind,
            contactChannel: 'in_app',
            moderationStatus: 'approved',
            publicationStatus: 'published',
            availabilityStatus: 'available',
            availableQuantity: spec.availableQuantity,
            country: 'Egypt',
            governorateName: area.city.governorate.nameAr,
            cityName: area.city.nameAr,
            districtName: area.nameAr,
            fullAddress: `${area.nameAr}، ${area.city.nameAr}، ${area.city.governorate.nameAr}`,
            attributes: spec.attributes as any,
            searchNormalizedText: searchText,
            approvedAt: createdAt,
            refreshedAt: createdAt,
            expiresAt,
            createdAt,
            isDemo: false,
          },
        });

        // Idempotent media upsert per listing
        for (let m = 0; m < spec.images.length; m++) {
          const mediaId = deterministicUuid(`media:${spec.seedKey}:${m}`);
          await tx.listingMedia.upsert({
            where: { id: mediaId },
            update: {
              publicUrl: spec.images[m],
              sortOrder: m,
              isPrimary: m === 0,
              processingStatus: 'ready',
            },
            create: {
              id: mediaId,
              listingId,
              mediaType: 'image',
              storageKey: `staging/seed/${spec.sectionSlug}/${listingId}-${m}.jpg`,
              publicUrl: spec.images[m],
              sortOrder: m,
              isPrimary: m === 0,
              processingStatus: 'ready',
            },
          });
        }

        sectionCounts[spec.sectionSlug] =
          (sectionCounts[spec.sectionSlug] || 0) + 1;
      }
    });
  }

  // 7. Synchronize PostGIS geometry centroids for all seeded listings
  await prisma.$executeRaw`
    UPDATE listings l
    SET
      physical_location = a.centroid,
      display_location  = a.centroid,
      latitude          = ST_Y(a.centroid),
      longitude         = ST_X(a.centroid)
    FROM areas a
    WHERE l.area_id = a.id
      AND l.account_id = ${sellerAccount.id}::uuid
  `;

  const elapsedSec = ((Date.now() - startedAt) / 1000).toFixed(2);
  console.log('\n==================== STAGING SEED REPORT ====================');
  console.log(`   Database:        ${dbName} (${host})`);
  console.log(`   Buyer:           ${buyer.fullName} (${buyer.phone})`);
  console.log(`   Seller:          ${seller.fullName} (${seller.phone})`);
  console.log(`   Seller Account:  ${sellerAccount.displayName}`);
  console.log('   Listings by section:');
  for (const s of ALL_SIX_SECTIONS) {
    console.log(`     - ${s}: ${sectionCounts[s] || 0}`);
  }
  console.log(`   Total Listings:  ${specs.length}`);
  console.log(`   Duration:        ${elapsedSec}s`);
  console.log('=============================================================');
}

main()
  .catch((err) => {
    console.error('❌ [seed-staging-marketplace-600] FAILED:', err);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
