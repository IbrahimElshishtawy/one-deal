import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { PrismaClient } = require('../backend/node_modules/@prisma/client');
const Redis = require('../backend/node_modules/ioredis');

const BASE_URL = 'http://127.0.0.1:3000/api/v1';
const HEALTH_URL = 'http://127.0.0.1:3000/health/live';
const RUN_TAG = Date.now().toString().slice(-6);

const prisma = new PrismaClient();
const redis = new Redis({ host: '127.0.0.1', port: 6379, lazyConnect: true });

const results = {
  startedAt: new Date().toISOString(),
  backendUrl: BASE_URL,
  environment: 'development (localhost:5432/marketspace)',
  tests: [],
  bugsFound: [],
  concurrency: {},
  dbVerification: {},
};

function recordTest(name, passed, details = '') {
  results.tests.push({ name, passed, details });
  const icon = passed ? 'PASS' : 'FAIL';
  console.log(`[${icon}] ${name}${details ? ` — ${details}` : ''}`);
  if (!passed) {
    results.bugsFound.push({ name, details });
  }
}

async function api(method, endpoint, { token, body, headers = {} } = {}) {
  const res = await fetch(`${BASE_URL}${endpoint}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...headers,
    },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = { raw: text };
  }
  return { status: res.status, ok: res.ok, data: json?.data ?? json, raw: json };
}

async function clearLocalOtpRateLimit() {
  try {
    await redis.del(
      'ratelimit:ip:127.0.0.1:auth:otp:send',
      'ratelimit:ip:127.0.0.1:auth:otp:verify',
      'ratelimit:ip:127.0.0.1:auth:login',
      'ratelimit:ip:127.0.0.1:/api/v1/admin/auth/login',
      'otp:ratelimit:ip:127.0.0.1',
    );
  } catch {
    // Ignore if Redis is unreachable
  }
}

async function registerAndLoginUser({
  label,
  role,
  phone,
  email,
  password,
  fullName,
}) {
  await clearLocalOtpRateLimit();
  const sendRes = await api('POST', '/auth/otp/send', {
    body: { phone },
  });
  if (!sendRes.ok || !sendRes.data?.devOtp) {
    return {
      label,
      role,
      phone,
      email,
      password,
      creationResult: `FAILED (${sendRes.status}): ${JSON.stringify(sendRes.raw)}`,
      loginResult: 'SKIPPED',
    };
  }

  const verifyRes = await api('POST', '/auth/otp/verify', {
    body: { phone, code: sendRes.data.devOtp },
  });
  const initialToken =
    verifyRes.data?.tokens?.accessToken ?? verifyRes.data?.accessToken;
  if (!verifyRes.ok || !initialToken) {
    return {
      label,
      role,
      phone,
      email,
      password,
      creationResult: `VERIFY_FAILED (${verifyRes.status})`,
      loginResult: 'SKIPPED',
    };
  }

  const userId = verifyRes.data.user?.id;

  // Update profile name/email
  await api('PATCH', '/users/me', {
    token: initialToken,
    body: { fullName, email },
  });

  // Set password via real API
  await api('POST', '/auth/password/set', {
    token: initialToken,
    body: { password },
  });

  // Login with password via real API (E.164 +20 format)
  const e164Phone = phone.startsWith('+20') ? phone : `+2${phone}`;
  const loginRes = await api('POST', '/auth/login', {
    body: { phone: e164Phone, password },
  });
  const loginToken =
    loginRes.data?.tokens?.accessToken ?? loginRes.data?.accessToken;

  return {
    label,
    role,
    userId,
    phone,
    email,
    password,
    sellerVerificationStatus: 'NOT_REQUESTED',
    creationResult: 'CREATED_VIA_OTP_API',
    loginResult:
      loginRes.ok && loginToken
        ? 'LOGIN_SUCCESS'
        : `LOGIN_FAILED (${loginRes.status})`,
    accessToken: loginToken ?? initialToken,
    refreshToken:
      loginRes.data?.tokens?.refreshToken ??
      verifyRes.data?.tokens?.refreshToken ??
      verifyRes.data?.refreshToken,
  };
}

async function main() {
  // 1. Safety Check
  const health = await fetch(HEALTH_URL).then((r) => r.json());
  recordTest(
    'Environment & Health Check (localhost dev)',
    health?.data?.status === 'ok',
    `status=${health?.data?.status}`,
  );

  // 2. Admin Login
  await clearLocalOtpRateLimit();
  const adminLogin = await api('POST', '/admin/auth/login', {
    body: {
      email: 'superadmin@dealone.eg',
      password: process.env.BOOTSTRAP_SUPER_ADMIN_PASSWORD || 'SuperAdmin!2026',
    },
  });
  const adminToken = adminLogin.data?.accessToken;
  recordTest('Admin Authentication', Boolean(adminToken), `status=${adminLogin.status}`);

  // 3. Discover Categories & Locations
  const catsRes = await api('GET', '/categories');
  const rootCats = Array.isArray(catsRes.data) ? catsRes.data : [];
  const subCat =
    rootCats.flatMap((c) => c.children || []).find((c) => c.slug) || rootCats[0];
  const categoryId = subCat?.id;

  const catFields = categoryId
    ? await prisma.categoryField.findMany({ where: { categoryId } })
    : [];
  const defaultAttributes = {};
  for (const f of catFields) {
    if (f.isRequired) {
      if (f.fieldType === 'number' || f.fieldType === 'integer') {
        defaultAttributes[f.fieldKey] = 3;
      } else if (f.fieldType === 'boolean') {
        defaultAttributes[f.fieldKey] = true;
      } else if (Array.isArray(f.options) && f.options.length > 0) {
        defaultAttributes[f.fieldKey] = String(f.options[0]);
      } else {
        defaultAttributes[f.fieldKey] = 'Standard';
      }
    }
  }

  const govRes = await api('GET', '/locations/governorates');
  const firstCity = govRes.data?.[0]?.cities?.[0];
  const cityId = firstCity?.id ?? 1;
  recordTest(
    'Catalog & Location Discovery',
    Boolean(categoryId && cityId),
    `category=${subCat?.slug} (${categoryId}), cityId=${cityId}`,
  );

  // 4. Create Multi-User Test Accounts (Phase 3 & 4)
  const accountSpecs = [
    { label: 'Buyer 01', role: 'buyer', suffix: '01', name: 'E2E Buyer One' },
    { label: 'Buyer 02', role: 'buyer', suffix: '02', name: 'E2E Buyer Two' },
    { label: 'Buyer 03', role: 'buyer', suffix: '03', name: 'E2E Buyer Three' },
    { label: 'Buyer 04', role: 'buyer', suffix: '04', name: 'E2E Buyer Four' },
    { label: 'Buyer 05', role: 'buyer', suffix: '05', name: 'E2E Buyer Five' },
    { label: 'Seller 01', role: 'seller_verified', suffix: '11', name: 'E2E Seller One' },
    { label: 'Seller 02', role: 'seller_verified', suffix: '12', name: 'E2E Seller Two' },
    { label: 'Seller 03', role: 'seller_verified', suffix: '13', name: 'E2E Seller Three' },
    { label: 'Unverified Seller', role: 'seller_unverified', suffix: '21', name: 'E2E Unverified Seller' },
    { label: 'Pending Seller', role: 'seller_pending', suffix: '22', name: 'E2E Pending Seller' },
    { label: 'Rejected Seller', role: 'seller_rejected', suffix: '23', name: 'E2E Rejected Seller' },
    { label: 'Unauthorized User', role: 'unauthorized', suffix: '31', name: 'E2E Unauthorized User' },
  ];

  const accounts = {};
  for (const spec of accountSpecs) {
    // Valid Egyptian 11-digit mobile: 010 + 8 digits
    const phone = `010${RUN_TAG}${spec.suffix}`;
    const email = `e2e.${spec.label.toLowerCase().replace(/\s+/g, '.')}.${RUN_TAG}@test.dealone.local`;
    const password = `TestPass!${RUN_TAG}${spec.suffix}`;
    const acc = await registerAndLoginUser({
      label: spec.label,
      role: spec.role,
      phone,
      email,
      password,
      fullName: spec.name,
    });
    accounts[spec.label] = acc;
  }

  // Apply & process seller verifications via real APIs
  for (const label of [
    'Seller 01',
    'Seller 02',
    'Seller 03',
    'Pending Seller',
    'Rejected Seller',
  ]) {
    const acc = accounts[label];
    const applyRes = await api('POST', '/seller-applications', {
      token: acc.accessToken,
      body: {
        sellerType: 'INDIVIDUAL',
        businessType: 'individual',
        marketplaceSections: ['real-estate', 'cars', 'home-appliances'],
        businessName: `${acc.label} Store ${RUN_TAG}`,
        businessDescription: 'Verified E2E test seller account for Deal One marketplace audit.',
        nationalIdNumber: `295010${RUN_TAG}${acc.phone.slice(-2)}`,
      },
    });
    if (!applyRes.ok) {
      console.error(`Apply failed for ${label}:`, JSON.stringify(applyRes.raw));
    }
    const appId = applyRes.data?.id;
    // Attach required verification documents (national_id_front + national_id_back)
    for (const docType of ['national_id_front', 'national_id_back']) {
      const upUrl = await api('POST', '/seller-applications/me/documents/upload-url', {
        token: acc.accessToken,
        body: {
          documentType: docType,
          fileName: `${docType}.jpg`,
          mimeType: 'image/jpeg',
          fileSizeBytes: 102400,
        },
      });
      const storageKey =
        upUrl.data?.storageKey ??
        `private/seller-verification/${acc.userId}/${appId}/${docType}-${RUN_TAG}.jpg`;
      await api('POST', '/seller-applications/me/documents', {
        token: acc.accessToken,
        body: {
          documentType: docType,
          storageKey,
          originalFileName: `${docType}.jpg`,
          mimeType: 'image/jpeg',
          fileSizeBytes: 102400,
        },
      });
    }

    // Submit application
    const submitRes = await api('POST', '/seller-applications/me/submit', {
      token: acc.accessToken,
      body: {},
    });
    if (!submitRes.ok) {
      console.error(`Submit failed for ${label}:`, submitRes.status, submitRes.raw);
    }

    if (label.startsWith('Seller 0')) {
      const approveRes = await api(
        'POST',
        `/admin/seller-applications/${appId}/approve`,
        {
          token: adminToken,
          body: { notes: 'E2E test verification approved' },
        },
      );
      acc.sellerVerificationStatus = approveRes.ok ? 'APPROVED' : `APPROVE_ERR(${approveRes.status})`;
      // Refresh login to pick up any updated claims/account
      const relogin = await api('POST', '/auth/login', {
        body: { phone: `+2${acc.phone}`, password: acc.password },
      });
      const reloginToken =
        relogin.data?.tokens?.accessToken ?? relogin.data?.accessToken;
      if (reloginToken) {
        acc.accessToken = reloginToken;
      }
    } else if (label === 'Pending Seller') {
      acc.sellerVerificationStatus = 'PENDING';
    } else if (label === 'Rejected Seller') {
      await api('POST', `/admin/seller-applications/${appId}/reject`, {
        token: adminToken,
        body: { reason: 'Incomplete E2E verification documents' },
      });
      acc.sellerVerificationStatus = 'REJECTED';
    }
  }

  for (const a of Object.values(accounts)) {
    if (a.loginResult !== 'LOGIN_SUCCESS') {
      console.error('Login check failed for:', a.label, a.creationResult, a.loginResult);
    }
  }
  recordTest(
    'Multi-User Account Creation & Verification Lifecycle (12 accounts)',
    Object.values(accounts).every((a) => a.loginResult === 'LOGIN_SUCCESS') &&
      accounts['Seller 01'].sellerVerificationStatus === 'APPROVED' &&
      accounts['Pending Seller'].sellerVerificationStatus === 'PENDING' &&
      accounts['Rejected Seller'].sellerVerificationStatus === 'REJECTED',
    `created=${Object.keys(accounts).length}`,
  );

  // 5. Seller Authorization Boundary Tests
  const unverifiedCreate = await api('POST', '/listings', {
    token: accounts['Unverified Seller'].accessToken,
    body: {
      categoryId,
      cityId,
      title: 'Unauthorized listing attempt from unverified seller',
      description: 'This listing must be rejected by SellerAuthorizationGuard.',
      price: 1000,
    },
  });
  const pendingCreate = await api('POST', '/listings', {
    token: accounts['Pending Seller'].accessToken,
    body: {
      categoryId,
      cityId,
      title: 'Unauthorized listing attempt from pending seller',
      description: 'This listing must be rejected by SellerAuthorizationGuard.',
      price: 1000,
    },
  });
  const rejectedCreate = await api('POST', '/listings', {
    token: accounts['Rejected Seller'].accessToken,
    body: {
      categoryId,
      cityId,
      title: 'Unauthorized listing attempt from rejected seller',
      description: 'This listing must be rejected by SellerAuthorizationGuard.',
      price: 1000,
    },
  });
  recordTest(
    'Seller Permission Enforcement (Unverified/Pending/Rejected blocked)',
    unverifiedCreate.status === 403 &&
      pendingCreate.status === 403 &&
      rejectedCreate.status === 403,
    `statuses=${unverifiedCreate.status},${pendingCreate.status},${rejectedCreate.status}`,
  );

  // 6. Create Real Test Listings (Phase 5)
  const testListings = [];
  async function createAndTrackListing(sellerLabel, payload, postAction) {
    const seller = accounts[sellerLabel];
    const mergedAttributes =
      payload.price > 0
        ? { ...defaultAttributes, ...(payload.attributes || {}) }
        : payload.attributes;
    const res = await api('POST', '/listings', {
      token: seller.accessToken,
      body: {
        categoryId,
        cityId,
        ...payload,
        ...(mergedAttributes ? { attributes: mergedAttributes } : {}),
      },
    });
    if (!res.ok && payload.price > 0) {
      console.error(`Listing create failed for ${sellerLabel}:`, res.status, JSON.stringify(res.raw));
    }
    const listing = res.data;
    if (res.ok && listing?.id && postAction) {
      await postAction(listing.id, seller);
    }
    const latest = listing?.id
      ? await prisma.listing.findUnique({ where: { id: listing.id } })
      : null;
    testListings.push({
      listingId: listing?.id ?? null,
      title: payload.title,
      sellerAccount: sellerLabel,
      category: subCat?.slug ?? categoryId,
      availableQuantity: latest?.availableQuantity ?? payload.availableQuantity ?? 1,
      initialStatus: latest?.publicationStatus ?? 'N/A',
      approvalStatus: latest?.moderationStatus ?? 'N/A',
      availabilityStatus: latest?.availabilityStatus ?? 'N/A',
      creationResult: res.ok ? 'CREATED' : `REJECTED (${res.status})`,
    });
    return { res, listing: latest };
  }

  // Listing 1: Multiple units (qty=5), approved & published
  const { listing: multiUnitListing } = await createAndTrackListing(
    'Seller 01',
    {
      title: `E2E Multi-Unit Item ${RUN_TAG}`,
      description: 'High quality item with 5 units available for E2E testing.',
      price: 2500,
      availableQuantity: 5,
    },
    async (id) => {
      await api('POST', `/admin/listings/${id}/approve`, {
        token: adminToken,
        body: { notes: 'Approved for E2E multi-unit test' },
      });
    },
  );

  // Listing 2: Single unit (qty=1), approved & published (CRITICAL CONCURRENCY TARGET)
  const { listing: singleUnitListing } = await createAndTrackListing(
    'Seller 01',
    {
      title: `E2E Single-Unit Exclusive Item ${RUN_TAG}`,
      description: 'Exclusive single-unit item (quantity=1) for 5-buyer race test.',
      price: 15000,
      availableQuantity: 1,
    },
    async (id) => {
      await api('POST', `/admin/listings/${id}/approve`, {
        token: adminToken,
        body: { notes: 'Approved for E2E concurrency test' },
      });
    },
  );

  // Listing 3: Pending approval
  const { listing: pendingListing } = await createAndTrackListing(
    'Seller 02',
    {
      title: `E2E Pending Approval Listing ${RUN_TAG}`,
      description: 'This listing remains pending admin moderation approval.',
      price: 3000,
    },
  );

  // Listing 4: Rejected listing
  const { listing: rejectedListing } = await createAndTrackListing(
    'Seller 02',
    {
      title: `E2E Rejected Listing ${RUN_TAG}`,
      description: 'This listing will be rejected by an administrator with a reason.',
      price: 4000,
    },
    async (id) => {
      await api('POST', `/admin/listings/${id}/reject`, {
        token: adminToken,
        body: { reason: 'E2E test rejection reason: missing clear specs' },
      });
    },
  );

  // Listing 5: Sold listing
  const { listing: soldListing } = await createAndTrackListing(
    'Seller 03',
    {
      title: `E2E Sold Listing ${RUN_TAG}`,
      description: 'This listing is approved then marked as sold by the seller.',
      price: 5500,
    },
    async (id, seller) => {
      await api('POST', `/admin/listings/${id}/approve`, {
        token: adminToken,
        body: {},
      });
      await api('PATCH', `/listings/${id}/availability`, {
        token: seller.accessToken,
        body: { availabilityStatus: 'sold' },
      });
    },
  );

  // Listing 6: Editable listing
  const { listing: editableListing } = await createAndTrackListing(
    'Seller 01',
    {
      title: `E2E Editable Listing ${RUN_TAG}`,
      description: 'Original description before seller edit operation.',
      price: 1200,
    },
    async (id, seller) => {
      await api('PUT', `/listings/${id}`, {
        token: seller.accessToken,
        body: {
          title: `E2E Edited Listing Title ${RUN_TAG}`,
          price: 1350,
        },
      });
    },
  );

  // Listing 7: Archived listing
  await createAndTrackListing(
    'Seller 03',
    {
      title: `E2E Archived Listing ${RUN_TAG}`,
      description: 'Listing created and archived by seller/admin lifecycle.',
      price: 900,
      saveAsDraft: true,
    },
    async (id, seller) => {
      await api('DELETE', `/listings/${id}`, { token: seller.accessToken });
    },
  );

  // Listing 8: Listing with optional attributes
  await createAndTrackListing('Seller 02', {
    title: `E2E Optional Fields Listing ${RUN_TAG}`,
    description: 'Listing with optional attributes payload for verification.',
    price: 7500,
    attributes: { color: 'Black', warrantyMonths: 12 },
  });

  // Listing 9: Invalid/missing required fields (must fail 400)
  const { res: invalidListingRes } = await createAndTrackListing('Seller 01', {
    title: 'Short',
    description: 'Too short',
    price: -50,
  });

  recordTest(
    'Test Listings Creation & Validation',
    Boolean(multiUnitListing && singleUnitListing && pendingListing && rejectedListing) &&
      invalidListingRes.status === 400,
    `created=${testListings.filter((l) => l.creationResult === 'CREATED').length}, invalidStatus=${invalidListingRes.status}`,
  );

  // 7. Public Visibility & Cross-Seller Ownership Checks (Phase 9 & 11)
  const publicFeed = await api('GET', `/listings?search=${RUN_TAG}`);
  const feedList = Array.isArray(publicFeed.data)
    ? publicFeed.data
    : (publicFeed.data?.items ?? publicFeed.data?.listings ?? []);
  const feedIds = new Set(feedList.map((x) => x.id));
  const pendingHidden = pendingListing ? !feedIds.has(pendingListing.id) : false;
  const rejectedHidden = rejectedListing ? !feedIds.has(rejectedListing.id) : false;
  const crossSellerEdit = await api('PUT', `/listings/${singleUnitListing.id}`, {
    token: accounts['Seller 02'].accessToken,
    body: { price: 1 },
  });
  const unauthApprove = await api('POST', `/admin/listings/${pendingListing.id}/approve`, {
    token: accounts['Unauthorized User'].accessToken,
    body: {},
  });
  recordTest(
    'Listing Visibility & Ownership/Admin Authorization',
    pendingHidden &&
      rejectedHidden &&
      crossSellerEdit.status === 403 &&
      (unauthApprove.status === 401 || unauthApprove.status === 403),
    `pendingHidden=${pendingHidden}, rejectedHidden=${rejectedHidden}, crossEdit=${crossSellerEdit.status}, unauthApprove=${unauthApprove.status}`,
  );

  // 8. Buyer-Seller Chat & Isolation (Phase 8)
  const conv1 = await api('POST', '/conversations', {
    token: accounts['Buyer 01'].accessToken,
    body: { listingId: multiUnitListing.id },
  });
  const conv2 = await api('POST', '/conversations', {
    token: accounts['Buyer 02'].accessToken,
    body: { listingId: multiUnitListing.id },
  });
  const msg1 = await api('POST', `/conversations/${conv1.data.id}/messages`, {
    token: accounts['Buyer 01'].accessToken,
    body: {
      text: 'Hello Seller 01, is this still available?',
      clientMessageId: `msg-${RUN_TAG}-1`,
    },
  });
  // Duplicate idempotency retry
  const msg1Dup = await api('POST', `/conversations/${conv1.data.id}/messages`, {
    token: accounts['Buyer 01'].accessToken,
    body: {
      text: 'Hello Seller 01, is this still available?',
      clientMessageId: `msg-${RUN_TAG}-1`,
    },
  });
  // Seller replies
  await api('POST', `/conversations/${conv1.data.id}/messages`, {
    token: accounts['Seller 01'].accessToken,
    body: { text: 'Yes, available! Let me know if you want to reserve.' },
  });
  // Buyer 03 unauthorized access to conv1
  const unauthConvRead = await api('GET', `/conversations/${conv1.data.id}/messages`, {
    token: accounts['Buyer 03'].accessToken,
  });
  const conv1Messages = await api('GET', `/conversations/${conv1.data.id}/messages`, {
    token: accounts['Buyer 01'].accessToken,
  });
  const conv2Messages = await api('GET', `/conversations/${conv2.data.id}/messages`, {
    token: accounts['Buyer 02'].accessToken,
  });
  const conv1List = Array.isArray(conv1Messages.data)
    ? conv1Messages.data
    : (conv1Messages.data?.messages ?? conv1Messages.data?.data ?? conv1Messages.data?.items ?? []);
  const conv2List = Array.isArray(conv2Messages.data)
    ? conv2Messages.data
    : (conv2Messages.data?.messages ?? conv2Messages.data?.data ?? conv2Messages.data?.items ?? []);
  recordTest(
    'Buyer-Seller Chat, Idempotency & Participant Isolation',
    conv1.ok &&
      conv2.ok &&
      msg1.data?.id === msg1Dup.data?.id &&
      unauthConvRead.status === 403 &&
      conv1List.length === 2 &&
      conv2List.length === 0,
    `msgIdMatch=${msg1.data?.id === msg1Dup.data?.id}, unauthRead=${unauthConvRead.status}, conv1Msgs=${conv1List.length}, conv2Msgs=${conv2List.length}`,
  );

  // 9. CRITICAL SINGLE-ITEM CONCURRENCY TEST (Phase 7)
  const buyers = ['Buyer 01', 'Buyer 02', 'Buyer 03', 'Buyer 04', 'Buyer 05'];
  const concurrentResponses = await Promise.all(
    buyers.map((bLabel, idx) =>
      api('POST', '/purchase-requests', {
        token: accounts[bLabel].accessToken,
        body: {
          listingId: singleUnitListing.id,
          quantity: 1,
          idempotencyKey: `race-${RUN_TAG}-${idx}`,
          buyerNotes: `Concurrent purchase attempt from ${bLabel}`,
        },
      }),
    ),
  );

  const winners = concurrentResponses
    .map((r, i) => ({ buyer: buyers[i], ...r }))
    .filter((r) => r.status === 201);
  const losers = concurrentResponses
    .map((r, i) => ({ buyer: buyers[i], ...r }))
    .filter((r) => r.status === 409);

  // Test network retry idempotency on winning buyer
  let retryMatches = false;
  let newKeyBlocked = false;
  if (winners.length === 1) {
    const winBuyer = winners[0].buyer;
    const winIdx = buyers.indexOf(winBuyer);
    const retryRes = await api('POST', '/purchase-requests', {
      token: accounts[winBuyer].accessToken,
      body: {
        listingId: singleUnitListing.id,
        quantity: 1,
        idempotencyKey: `race-${RUN_TAG}-${winIdx}`,
      },
    });
    retryMatches = retryRes.data?.id === winners[0].data?.id;

    const newKeyRes = await api('POST', '/purchase-requests', {
      token: accounts[winBuyer].accessToken,
      body: {
        listingId: singleUnitListing.id,
        quantity: 1,
        idempotencyKey: `race-second-${RUN_TAG}-${winIdx}`,
      },
    });
    newKeyBlocked = newKeyRes.status === 409;
  }

  // Inspect actual DB state
  const dbListingAfterRace = await prisma.listing.findUnique({
    where: { id: singleUnitListing.id },
  });
  const dbRequestsAfterRace = await prisma.purchaseRequest.findMany({
    where: { listingId: singleUnitListing.id },
  });

  const concurrencyPassed =
    winners.length === 1 &&
    losers.length === 4 &&
    retryMatches &&
    newKeyBlocked &&
    dbListingAfterRace.availableQuantity === 0 &&
    dbListingAfterRace.availabilityStatus === 'reserved' &&
    dbRequestsAfterRace.length === 1;

  results.concurrency = {
    listingId: singleUnitListing.id,
    totalAttempts: buyers.length,
    winners: winners.map((w) => ({ buyer: w.buyer, requestId: w.data?.id, status: w.status })),
    losers: losers.map((l) => ({ buyer: l.buyer, status: l.status })),
    idempotentRetryMatched: retryMatches,
    duplicateNewKeyBlocked: newKeyBlocked,
    dbAvailableQuantity: dbListingAfterRace.availableQuantity,
    dbAvailabilityStatus: dbListingAfterRace.availabilityStatus,
    dbPurchaseRequestCount: dbRequestsAfterRace.length,
  };

  recordTest(
    'CRITICAL 5-Buyer Single-Item Concurrency Test',
    concurrencyPassed,
    `winners=${winners.length}, losers=${losers.length}, dbQty=${dbListingAfterRace.availableQuantity}, dbStatus=${dbListingAfterRace.availabilityStatus}`,
  );

  // 10. Seller Complete & Buyer Data Isolation (Phase 10 & 11)
  if (winners.length === 1) {
    const winReqId = winners[0].data.id;
    const completeRes = await api('PATCH', `/purchase-requests/${winReqId}/respond`, {
      token: accounts['Seller 01'].accessToken,
      body: { action: 'COMPLETE', sellerNotes: 'Handed over to buyer' },
    });
    const dbListingAfterComplete = await prisma.listing.findUnique({
      where: { id: singleUnitListing.id },
    });
    recordTest(
      'Seller Completes Purchase Request -> Listing Marked SOLD',
      completeRes.ok &&
        completeRes.data?.status === 'COMPLETED' &&
        dbListingAfterComplete.availabilityStatus === 'sold',
      `status=${completeRes.data?.status}, listing=${dbListingAfterComplete.availabilityStatus}`,
    );
  }

  // Verify buyer data isolation
  const buyer1Reqs = await api('GET', '/purchase-requests/my', {
    token: accounts['Buyer 01'].accessToken,
  });
  const buyer2Reqs = await api('GET', '/purchase-requests/my', {
    token: accounts['Buyer 02'].accessToken,
  });
  const seller1Reqs = await api('GET', '/purchase-requests/seller', {
    token: accounts['Seller 01'].accessToken,
  });
  const seller2Reqs = await api('GET', '/purchase-requests/seller', {
    token: accounts['Seller 02'].accessToken,
  });
  recordTest(
    'Buyer & Seller Purchase Request Isolation',
    buyer1Reqs.ok &&
      buyer2Reqs.ok &&
      seller1Reqs.ok &&
      seller2Reqs.ok &&
      seller2Reqs.data.length === 0,
    `seller1Reqs=${seller1Reqs.data?.length}, seller2Reqs=${seller2Reqs.data?.length}`,
  );

  // 10b. Multi-Unit Purchase Rejection Restores Inventory + Seller Center Stats + Buyer Account
  const multiReq = await api('POST', '/purchase-requests', {
    token: accounts['Buyer 03'].accessToken,
    body: {
      listingId: multiUnitListing.id,
      quantity: 2,
      idempotencyKey: `multi-reject-${RUN_TAG}`,
    },
  });
  const afterReserve = await prisma.listing.findUnique({
    where: { id: multiUnitListing.id },
  });
  await api('PATCH', `/purchase-requests/${multiReq.data.id}/respond`, {
    token: accounts['Seller 01'].accessToken,
    body: { action: 'REJECT', rejectionReason: 'Out of stock in selected color' },
  });
  const afterReject = await prisma.listing.findUnique({
    where: { id: multiUnitListing.id },
  });
  recordTest(
    'Purchase Rejection Restores Available Quantity Atomically',
    multiReq.status === 201 &&
      afterReserve.availableQuantity === 3 &&
      afterReject.availableQuantity === 5 &&
      afterReject.availabilityStatus === 'available',
    `afterReserve=${afterReserve.availableQuantity}, afterReject=${afterReject.availableQuantity}`,
  );

  // Buyer Account Management (favorites, sessions, support)
  const favRes = await api('POST', `/favorites/${multiUnitListing.id}`, {
    token: accounts['Buyer 01'].accessToken,
    body: {},
  });
  const sessionsRes = await api('GET', '/auth/sessions', {
    token: accounts['Buyer 01'].accessToken,
  });
  const sellerDash = await api('GET', '/seller-center/dashboard', {
    token: accounts['Seller 01'].accessToken,
  });
  const buyerDash = await api('GET', '/seller-center/dashboard', {
    token: accounts['Buyer 01'].accessToken,
  });
  recordTest(
    'Buyer Account & Seller Center Authorization Consistency',
    favRes.ok &&
      sessionsRes.ok &&
      sellerDash.ok &&
      buyerDash.status === 403,
    `fav=${favRes.status}, sessions=${sessionsRes.status}, sellerDash=${sellerDash.status}, buyerDash=${buyerDash.status}`,
  );

  // 11. Write test-results deliverables
  const outDir = path.resolve('test-results');
  fs.mkdirSync(outDir, { recursive: true });

  const safeAccountsJson = Object.values(accounts).map((a) => ({
    label: a.label,
    role: a.role,
    userId: a.userId,
    email: a.email,
    phone: a.phone,
    password: a.password,
    sellerVerificationStatus: a.sellerVerificationStatus,
    creationResult: a.creationResult,
    loginResult: a.loginResult,
  }));

  fs.writeFileSync(
    path.join(outDir, 'deal-one-test-accounts.json'),
    JSON.stringify(safeAccountsJson, null, 2),
  );

  const accountsMd = [
    '# Deal One — E2E Test Accounts (Local Test Environment Only)',
    '',
    '| Account | Role | Email | Phone | Password | Seller Status | Creation | Login |',
    '|---|---|---|---|---|---|---|---|',
    ...safeAccountsJson.map(
      (a) =>
        `| ${a.label} | ${a.role} | \`${a.email}\` | \`${a.phone}\` | \`${a.password}\` | ${a.sellerVerificationStatus} | ${a.creationResult} | ${a.loginResult} |`,
    ),
    '',
  ].join('\n');
  fs.writeFileSync(path.join(outDir, 'deal-one-test-accounts.md'), accountsMd);

  fs.writeFileSync(
    path.join(outDir, 'deal-one-test-listings.json'),
    JSON.stringify(testListings, null, 2),
  );

  fs.writeFileSync(
    path.join(outDir, 'e2e-run-summary.json'),
    JSON.stringify(results, null, 2),
  );

  await prisma.$disconnect();
  redis.disconnect();
  console.log('\n=== SUMMARY ===');
  console.log(
    `Passed: ${results.tests.filter((t) => t.passed).length}/${results.tests.length}`,
  );
  if (results.bugsFound.length > 0) {
    process.exitCode = 1;
  }
}

main().catch(async (err) => {
  console.error('E2E Fatal Error:', err);
  await prisma.$disconnect();
  redis.disconnect();
  process.exit(1);
});
