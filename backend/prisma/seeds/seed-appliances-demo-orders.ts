import 'dotenv/config';
import {
  OrderPaymentMethod,
  OrderPaymentStatus,
  OrderStatus,
  PrismaClient,
} from '@prisma/client';

const prisma = new PrismaClient();

const DEMO_PREFIX = 'DEMO-APP-';
const DEMO_BUYER_PHONE = '+201099990001';

const DEMO_ORDERS: Array<{
  orderNumber: string;
  status: OrderStatus;
  paymentStatus: OrderPaymentStatus;
  paymentMethod: OrderPaymentMethod;
  itemIndices: number[];
  customerName: string;
  city: string;
  notes: string;
}> = [
  {
    orderNumber: 'DEMO-APP-001',
    status: OrderStatus.PENDING_SELLER,
    paymentStatus: OrderPaymentStatus.PENDING,
    paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
    itemIndices: [0],
    customerName: 'عميل اختباري — أحمد محمود',
    city: 'مدينة نصر',
    notes: 'يرجى التواصل قبل التوصيل بساعة',
  },
  {
    orderNumber: 'DEMO-APP-002',
    status: OrderStatus.PENDING_SELLER,
    paymentStatus: OrderPaymentStatus.PENDING,
    paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
    itemIndices: [2, 4],
    customerName: 'عميل اختباري — سارة خالد',
    city: 'التجمع الخامس',
    notes: 'طلب متعدد المنتجات لغرفة المعيشة',
  },
  {
    orderNumber: 'DEMO-APP-003',
    status: OrderStatus.CONFIRMED,
    paymentStatus: OrderPaymentStatus.PENDING,
    paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
    itemIndices: [1],
    customerName: 'عميل اختباري — كريم عادل',
    city: 'المعادي',
    notes: 'تم تأكيد الطلب وجاري جدولة التجهيز',
  },
  {
    orderNumber: 'DEMO-APP-004',
    status: OrderStatus.PROCESSING,
    paymentStatus: OrderPaymentStatus.PAID,
    paymentMethod: OrderPaymentMethod.ONLINE_GATEWAY,
    itemIndices: [3],
    customerName: 'عميل اختباري — ندى حسام',
    city: 'الشيخ زايد',
    notes: 'تغليف آمن للمرآة الديكورية',
  },
  {
    orderNumber: 'DEMO-APP-005',
    status: OrderStatus.READY_FOR_SHIPMENT,
    paymentStatus: OrderPaymentStatus.PAID,
    paymentMethod: OrderPaymentMethod.BANK_TRANSFER,
    itemIndices: [4],
    customerName: 'عميل اختباري — عمر طارق',
    city: 'الدقي',
    notes: 'جاهز للتسليم لشركة الشحن',
  },
  {
    orderNumber: 'DEMO-APP-006',
    status: OrderStatus.SHIPPED,
    paymentStatus: OrderPaymentStatus.PAID,
    paymentMethod: OrderPaymentMethod.ONLINE_GATEWAY,
    itemIndices: [0],
    customerName: 'عميل اختباري — ياسمين شريف',
    city: 'مصر الجديدة',
    notes: 'خرج للتوصيل مع مندوب الشحن',
  },
  {
    orderNumber: 'DEMO-APP-007',
    status: OrderStatus.DELIVERED,
    paymentStatus: OrderPaymentStatus.PAID,
    paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
    itemIndices: [2],
    customerName: 'عميل اختباري — محمد سامي',
    city: '6 أكتوبر',
    notes: 'تم التسليم بنجاح للعميل',
  },
  {
    orderNumber: 'DEMO-APP-008',
    status: OrderStatus.CANCELLED,
    paymentStatus: OrderPaymentStatus.FAILED,
    paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
    itemIndices: [3],
    customerName: 'عميل اختباري — هبة مصطفى',
    city: 'المهندسين',
    notes: 'تم الإلغاء بناءً على طلب العميل قبل التجهيز',
  },
];

async function main() {
  const isCleanup = process.argv.includes('--cleanup');
  const dbUrl = new URL(process.env.DATABASE_URL || '');
  if (dbUrl.hostname !== 'localhost' && dbUrl.hostname !== '127.0.0.1') {
    throw new Error(`Refusing to seed non-local DB host "${dbUrl.hostname}".`);
  }

  if (isCleanup) {
    const deleted = await prisma.order.deleteMany({
      where: { orderNumber: { startsWith: DEMO_PREFIX } },
    });
    console.log(`[seed-appliances-demo-orders] Cleaned up ${deleted.count} demo orders.`);
    return;
  }

  // 1. Find existing seller account for 01223070571
  const account = await prisma.account.findFirst({
    where: {
      owner: { phone: { in: ['+201223070571', '01223070571'] } },
      deletedAt: null,
    },
    select: { id: true, ownerUserId: true },
  });
  if (!account) {
    throw new Error('Existing seller account for 01223070571 not found.');
  }

  // 2. Find seller's real home-appliances listings
  const listings = await prisma.listing.findMany({
    where: {
      accountId: account.id,
      deletedAt: null,
      category: {
        OR: [
          { slug: 'home-appliances' },
          { parent: { slug: 'home-appliances' } },
        ],
      },
    },
    orderBy: { createdAt: 'asc' },
    select: { id: true, title: true, price: true, currency: true },
  });
  if (listings.length === 0) {
    throw new Error('No home-appliances listings found for seller.');
  }

  // 3. Upsert isolated demo buyer (clearly marked isDemo: true)
  const demoBuyer = await prisma.user.upsert({
    where: { phone: DEMO_BUYER_PHONE },
    update: { isDemo: true },
    create: {
      phone: DEMO_BUYER_PHONE,
      fullName: 'عميل اختباري — Deal One',
      isPhoneVerified: true,
      isDemo: true,
    },
    select: { id: true },
  });

  let created = 0;
  let skipped = 0;

  for (const spec of DEMO_ORDERS) {
    const existing = await prisma.order.findUnique({
      where: { orderNumber: spec.orderNumber },
      select: { id: true },
    });
    if (existing) {
      skipped++;
      continue;
    }

    const picked = spec.itemIndices.map((idx) => listings[idx % listings.length]);
    const subtotal = picked.reduce((sum, l) => sum + Number(l.price), 0);
    const shipping = 150;
    const total = subtotal + shipping;

    await prisma.$transaction(async (tx) => {
      const attempt = await tx.checkoutAttempt.create({
        data: {
          buyerUserId: demoBuyer.id,
          sellerAccountId: account.id,
          idempotencyKey: `idem-${spec.orderNumber}`,
          requestHash: `hash-${spec.orderNumber}`,
          paymentMethod: spec.paymentMethod,
          subtotalAmount: subtotal,
          totalAmount: total,
          expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1000),
          status: 'COMPLETED',
        },
        select: { id: true },
      });

      const order = await tx.order.create({
        data: {
          orderNumber: spec.orderNumber,
          buyerUserId: demoBuyer.id,
          sellerAccountId: account.id,
          checkoutAttemptId: attempt.id,
          status: spec.status,
          paymentStatus: spec.paymentStatus,
          paymentMethod: spec.paymentMethod,
          subtotalAmount: subtotal,
          shippingAmount: shipping,
          discountAmount: 0,
          totalAmount: total,
          currency: 'EGP',
          notes: spec.notes,
        },
        select: { id: true },
      });

      for (const item of picked) {
        await tx.orderItem.create({
          data: {
            orderId: order.id,
            listingId: item.id,
            titleSnapshot: item.title,
            unitPriceSnapshot: item.price,
            quantity: 1,
            lineTotalAmount: item.price,
            currency: item.currency || 'EGP',
          },
        });
      }

      await tx.orderAddress.create({
        data: {
          orderId: order.id,
          recipientName: spec.customerName,
          recipientPhone: DEMO_BUYER_PHONE,
          governorate: 'القاهرة',
          city: spec.city,
          streetAddress: 'شارع اختباري 10 — بيانات تجريبية',
        },
      });

      await tx.orderPayment.create({
        data: {
          orderId: order.id,
          buyerUserId: demoBuyer.id,
          sellerAccountId: account.id,
          method: spec.paymentMethod,
          status: spec.paymentStatus,
          amount: total,
          currency: 'EGP',
        },
      });

      await tx.orderStatusHistory.create({
        data: {
          orderId: order.id,
          toStatus: spec.status,
          actorType: 'SYSTEM',
          reason: `Demo seed state: ${spec.status}`,
        },
      });
    });

    created++;
  }

  console.log('[seed-appliances-demo-orders] Summary:', { created, skipped });
}

main()
  .catch((e) => {
    console.error(e);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
