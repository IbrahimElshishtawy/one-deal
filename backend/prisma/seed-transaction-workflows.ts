import {
  PrismaClient,
  UnifiedTransactionStatus,
  WorkflowVersionStatus,
} from '@prisma/client';

const prisma = new PrismaClient();

interface DomainWorkflowSeed {
  code: string;
  sectionSlug: string;
  transactionType: string;
  nameEn: string;
  nameAr: string;
  steps: Array<{
    stepKey: string;
    nameEn: string;
    nameAr: string;
    mappedMainStatus: UnifiedTransactionStatus;
    isTerminal?: boolean;
    allowCancellation?: boolean;
    responsibleRoles: string[];
    slaHours?: number;
  }>;
  transitions: Array<{
    fromStepKey: string;
    toStepKey: string;
    actionKey: string;
    labelEn: string;
    labelAr: string;
    allowedRoles: string[];
  }>;
}

const DOMAIN_WORKFLOWS: DomainWorkflowSeed[] = [
  {
    code: 'real-estate-standard',
    sectionSlug: 'real-estate',
    transactionType: 'PROPERTY_DEAL',
    nameEn: 'Real Estate & Lands Transaction Workflow',
    nameAr: 'مسار تعاملات العقارات والأراضي',
    steps: [
      { stepKey: 'inquiry', nameEn: 'Property Inquiry', nameAr: 'استفسار عقاري', mappedMainStatus: 'INITIATED', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'viewing', nameEn: 'Viewing Appointment', nameAr: 'موعد المعاينة', mappedMainStatus: 'IN_PROGRESS', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 72 },
      { stepKey: 'negotiation', nameEn: 'Negotiation & Offer', nameAr: 'التفاوض والعرض', mappedMainStatus: 'NEGOTIATING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 72 },
      { stepKey: 'agreement', nameEn: 'Purchase/Rental Agreement', nameAr: 'الاتفاق المبدئي', mappedMainStatus: 'AGREEMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 72 },
      { stepKey: 'external_payment', nameEn: 'External Payment Tracking', nameAr: 'متابعة الدفع الخارجي', mappedMainStatus: 'PAYMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER', 'ADMIN'], slaHours: 120 },
      { stepKey: 'handover', nameEn: 'Documentation & Handover', nameAr: 'التوثيق والتسليم', mappedMainStatus: 'AWAITING_ACCEPTANCE', allowCancellation: false, responsibleRoles: ['SELLER', 'BUYER'] },
      { stepKey: 'completed', nameEn: 'Completed', nameAr: 'مكتمل', mappedMainStatus: 'COMPLETED', isTerminal: true, allowCancellation: false, responsibleRoles: ['BUYER'] },
    ],
    transitions: [
      { fromStepKey: 'inquiry', toStepKey: 'viewing', actionKey: 'schedule_viewing', labelEn: 'Schedule Viewing', labelAr: 'تحديد موعد معاينة', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'inquiry', toStepKey: 'negotiation', actionKey: 'start_negotiation', labelEn: 'Start Negotiation', labelAr: 'بدء التفاوض', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'viewing', toStepKey: 'negotiation', actionKey: 'confirm_viewing', labelEn: 'Confirm Viewing', labelAr: 'تأكيد المعاينة', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'negotiation', toStepKey: 'agreement', actionKey: 'accept_offer', labelEn: 'Accept Offer', labelAr: 'قبول العرض', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'agreement', toStepKey: 'external_payment', actionKey: 'sign_agreement', labelEn: 'Approve Agreement', labelAr: 'اعتماد الاتفاق', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'external_payment', toStepKey: 'handover', actionKey: 'confirm_payment', labelEn: 'Confirm Payment', labelAr: 'تأكيد الدفع', allowedRoles: ['SELLER', 'ADMIN'] },
      { fromStepKey: 'handover', toStepKey: 'completed', actionKey: 'confirm_handover', labelEn: 'Confirm Handover', labelAr: 'تأكيد الاستلام', allowedRoles: ['BUYER'] },
    ],
  },
  {
    code: 'appliances-decor-standard',
    sectionSlug: 'appliances-decor',
    transactionType: 'PRODUCT_ORDER',
    nameEn: 'Appliances & Decor Workflow',
    nameAr: 'مسار تعاملات الأجهزة والديكور',
    steps: [
      { stepKey: 'request', nameEn: 'Product Inquiry / Request', nameAr: 'طلب منتج', mappedMainStatus: 'INITIATED', responsibleRoles: ['BUYER'], slaHours: 24 },
      { stepKey: 'negotiation', nameEn: 'Quotation & Negotiation', nameAr: 'التسعير والتفاوض', mappedMainStatus: 'NEGOTIATING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'agreement', nameEn: 'Agreement', nameAr: 'الاتفاق', mappedMainStatus: 'AGREEMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 24 },
      { stepKey: 'payment', nameEn: 'Payment', nameAr: 'الدفع', mappedMainStatus: 'PAYMENT_PENDING', responsibleRoles: ['BUYER', 'ADMIN'], slaHours: 48 },
      { stepKey: 'preparation', nameEn: 'Inventory & Preparation', nameAr: 'التجهيز والتأكد من المخزون', mappedMainStatus: 'IN_PROGRESS', responsibleRoles: ['SELLER'], slaHours: 72 },
      { stepKey: 'shipping', nameEn: 'Shipping & Delivery', nameAr: 'الشحن والتوصيل', mappedMainStatus: 'AWAITING_ACCEPTANCE', allowCancellation: false, responsibleRoles: ['SELLER', 'BUYER'] },
      { stepKey: 'completed', nameEn: 'Delivery Confirmed', nameAr: 'تم تأكيد الاستلام', mappedMainStatus: 'COMPLETED', isTerminal: true, allowCancellation: false, responsibleRoles: ['BUYER'] },
    ],
    transitions: [
      { fromStepKey: 'request', toStepKey: 'negotiation', actionKey: 'submit_quote', labelEn: 'Submit Quotation', labelAr: 'تقديم عرض سعر', allowedRoles: ['SELLER'] },
      { fromStepKey: 'negotiation', toStepKey: 'agreement', actionKey: 'accept_offer', labelEn: 'Accept Offer', labelAr: 'قبول العرض', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'agreement', toStepKey: 'payment', actionKey: 'confirm_agreement', labelEn: 'Confirm Agreement', labelAr: 'اعتماد الاتفاق', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'payment', toStepKey: 'preparation', actionKey: 'mark_paid', labelEn: 'Confirm Payment', labelAr: 'تأكيد الدفع', allowedRoles: ['SYSTEM', 'SELLER', 'ADMIN'] },
      { fromStepKey: 'preparation', toStepKey: 'shipping', actionKey: 'mark_shipped', labelEn: 'Ship Order', labelAr: 'بدء الشحن', allowedRoles: ['SELLER'] },
      { fromStepKey: 'shipping', toStepKey: 'completed', actionKey: 'confirm_delivery', labelEn: 'Confirm Delivery', labelAr: 'تأكيد الاستلام', allowedRoles: ['BUYER'] },
    ],
  },
  {
    code: 'services-standard',
    sectionSlug: 'services',
    transactionType: 'SERVICE_CONTRACT',
    nameEn: 'Services Execution Workflow',
    nameAr: 'مسار تعاملات الخدمات',
    steps: [
      { stepKey: 'request', nameEn: 'Service Request & Scope', nameAr: 'طلب الخدمة وتحديد النطاق', mappedMainStatus: 'INITIATED', responsibleRoles: ['BUYER'], slaHours: 48 },
      { stepKey: 'inspection', nameEn: 'Site Inspection', nameAr: 'المعاينة الفنية', mappedMainStatus: 'IN_PROGRESS', responsibleRoles: ['SELLER', 'BUYER'], slaHours: 72 },
      { stepKey: 'negotiation', nameEn: 'Quotation & Negotiation', nameAr: 'عرض السعر والتفاوض', mappedMainStatus: 'NEGOTIATING', responsibleRoles: ['SELLER', 'BUYER'], slaHours: 48 },
      { stepKey: 'agreement', nameEn: 'Service Agreement & Schedule', nameAr: 'الاتفاق والجدولة', mappedMainStatus: 'AGREEMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'execution', nameEn: 'Execution Milestones', nameAr: 'تنفيذ مراحل الخدمة', mappedMainStatus: 'IN_PROGRESS', allowCancellation: false, responsibleRoles: ['SELLER'] },
      { stepKey: 'acceptance', nameEn: 'Service Delivery & Acceptance', nameAr: 'تسليم وقبول الخدمة', mappedMainStatus: 'AWAITING_ACCEPTANCE', allowCancellation: false, responsibleRoles: ['BUYER'] },
      { stepKey: 'completed', nameEn: 'Completed', nameAr: 'مكتمل', mappedMainStatus: 'COMPLETED', isTerminal: true, allowCancellation: false, responsibleRoles: ['BUYER'] },
    ],
    transitions: [
      { fromStepKey: 'request', toStepKey: 'inspection', actionKey: 'request_inspection', labelEn: 'Schedule Inspection', labelAr: 'جدولة معاينة', allowedRoles: ['SELLER', 'BUYER'] },
      { fromStepKey: 'request', toStepKey: 'negotiation', actionKey: 'submit_quote', labelEn: 'Submit Quotation', labelAr: 'تقديم عرض سعر', allowedRoles: ['SELLER'] },
      { fromStepKey: 'inspection', toStepKey: 'negotiation', actionKey: 'complete_inspection', labelEn: 'Complete Inspection', labelAr: 'إتمام المعاينة', allowedRoles: ['SELLER'] },
      { fromStepKey: 'negotiation', toStepKey: 'agreement', actionKey: 'accept_offer', labelEn: 'Accept Quotation', labelAr: 'قبول العرض', allowedRoles: ['BUYER'] },
      { fromStepKey: 'agreement', toStepKey: 'execution', actionKey: 'start_execution', labelEn: 'Start Execution', labelAr: 'بدء التنفيذ', allowedRoles: ['SELLER'] },
      { fromStepKey: 'execution', toStepKey: 'acceptance', actionKey: 'deliver_service', labelEn: 'Mark Service Delivered', labelAr: 'تسليم الخدمة', allowedRoles: ['SELLER'] },
      { fromStepKey: 'acceptance', toStepKey: 'completed', actionKey: 'accept_service', labelEn: 'Accept Service', labelAr: 'قبول الخدمة وإغلاقها', allowedRoles: ['BUYER'] },
    ],
  },
  {
    code: 'building-materials-standard',
    sectionSlug: 'building-materials',
    transactionType: 'MATERIAL_SUPPLY',
    nameEn: 'Building Materials Supply Workflow',
    nameAr: 'مسار توريد مواد البناء',
    steps: [
      { stepKey: 'request', nameEn: 'Material Request & Quantities', nameAr: 'طلب مواد وكميات', mappedMainStatus: 'INITIATED', responsibleRoles: ['BUYER'], slaHours: 48 },
      { stepKey: 'quotations', nameEn: 'Multi-Supplier Quotations', nameAr: 'عروض الموردين والمقارنة', mappedMainStatus: 'OFFER_PENDING', responsibleRoles: ['SELLER', 'BUYER'], slaHours: 72 },
      { stepKey: 'negotiation', nameEn: 'Negotiation', nameAr: 'التفاوض', mappedMainStatus: 'NEGOTIATING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'agreement', nameEn: 'Supply Agreement', nameAr: 'اتفاق التوريد', mappedMainStatus: 'AGREEMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'payment', nameEn: 'Payment Tracking', nameAr: 'متابعة الدفع', mappedMainStatus: 'PAYMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER', 'ADMIN'], slaHours: 72 },
      { stepKey: 'delivery', nameEn: 'Partial/Complete Delivery', nameAr: 'التوريد والاستلام', mappedMainStatus: 'AWAITING_ACCEPTANCE', allowCancellation: false, responsibleRoles: ['SELLER', 'BUYER'] },
      { stepKey: 'completed', nameEn: 'Quantities Accepted', nameAr: 'تم استلام الكميات', mappedMainStatus: 'COMPLETED', isTerminal: true, allowCancellation: false, responsibleRoles: ['BUYER'] },
    ],
    transitions: [
      { fromStepKey: 'request', toStepKey: 'quotations', actionKey: 'publish_request', labelEn: 'Open for Quotations', labelAr: 'فتح لتلقي العروض', allowedRoles: ['BUYER'] },
      { fromStepKey: 'quotations', toStepKey: 'negotiation', actionKey: 'start_negotiation', labelEn: 'Negotiate Offer', labelAr: 'بدء التفاوض', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'negotiation', toStepKey: 'agreement', actionKey: 'accept_offer', labelEn: 'Accept Supply Offer', labelAr: 'قبول عرض التوريد', allowedRoles: ['BUYER'] },
      { fromStepKey: 'agreement', toStepKey: 'payment', actionKey: 'confirm_agreement', labelEn: 'Approve Supply Agreement', labelAr: 'اعتماد اتفاق التوريد', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'payment', toStepKey: 'delivery', actionKey: 'confirm_payment', labelEn: 'Confirm Payment', labelAr: 'تأكيد الدفع', allowedRoles: ['SELLER', 'ADMIN', 'SYSTEM'] },
      { fromStepKey: 'delivery', toStepKey: 'completed', actionKey: 'accept_quantities', labelEn: 'Accept Delivered Quantities', labelAr: 'تأكيد استلام الكميات', allowedRoles: ['BUYER'] },
    ],
  },
  {
    code: 'cars-standard',
    sectionSlug: 'cars',
    transactionType: 'VEHICLE_DEAL',
    nameEn: 'Cars & Vehicles Workflow',
    nameAr: 'مسار تعاملات السيارات',
    steps: [
      { stepKey: 'inquiry', nameEn: 'Vehicle Inquiry', nameAr: 'استفسار عن سيارة', mappedMainStatus: 'INITIATED', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'inspection', nameEn: 'Inspection & Verification', nameAr: 'الفحص والمعاينة', mappedMainStatus: 'IN_PROGRESS', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 72 },
      { stepKey: 'negotiation', nameEn: 'Negotiation & Offer', nameAr: 'التفاوض وعرض الشراء', mappedMainStatus: 'NEGOTIATING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'agreement', nameEn: 'Purchase Agreement', nameAr: 'اتفاق البيع', mappedMainStatus: 'AGREEMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER'], slaHours: 48 },
      { stepKey: 'payment', nameEn: 'Payment Tracking', nameAr: 'متابعة الدفع', mappedMainStatus: 'PAYMENT_PENDING', responsibleRoles: ['BUYER', 'SELLER', 'ADMIN'], slaHours: 72 },
      { stepKey: 'handover', nameEn: 'Vehicle Handover', nameAr: 'تسليم السيارة', mappedMainStatus: 'AWAITING_ACCEPTANCE', allowCancellation: false, responsibleRoles: ['SELLER', 'BUYER'] },
      { stepKey: 'completed', nameEn: 'Completed', nameAr: 'مكتمل', mappedMainStatus: 'COMPLETED', isTerminal: true, allowCancellation: false, responsibleRoles: ['BUYER'] },
    ],
    transitions: [
      { fromStepKey: 'inquiry', toStepKey: 'inspection', actionKey: 'schedule_inspection', labelEn: 'Schedule Inspection', labelAr: 'جدولة فحص', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'inspection', toStepKey: 'negotiation', actionKey: 'verify_vehicle', labelEn: 'Complete Verification', labelAr: 'تأكيد الفحص', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'negotiation', toStepKey: 'agreement', actionKey: 'accept_offer', labelEn: 'Accept Offer', labelAr: 'قبول العرض', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'agreement', toStepKey: 'payment', actionKey: 'sign_agreement', labelEn: 'Approve Agreement', labelAr: 'اعتماد الاتفاق', allowedRoles: ['BUYER', 'SELLER'] },
      { fromStepKey: 'payment', toStepKey: 'handover', actionKey: 'confirm_payment', labelEn: 'Confirm Payment', labelAr: 'تأكيد الدفع', allowedRoles: ['SELLER', 'ADMIN'] },
      { fromStepKey: 'handover', toStepKey: 'completed', actionKey: 'confirm_handover', labelEn: 'Confirm Handover', labelAr: 'تأكيد الاستلام', allowedRoles: ['BUYER'] },
    ],
  },
  {
    code: 'fashion-standard',
    sectionSlug: 'fashion',
    transactionType: 'FASHION_ORDER',
    nameEn: 'Fashion & Clothing Workflow',
    nameAr: 'مسار تعاملات الأزياء والملابس',
    steps: [
      { stepKey: 'request', nameEn: 'Product & Variant Selection', nameAr: 'اختيار المنتج والمقاس واللون', mappedMainStatus: 'INITIATED', responsibleRoles: ['BUYER'], slaHours: 24 },
      { stepKey: 'confirmation', nameEn: 'Stock Validation & Confirmation', nameAr: 'التحقق من المخزون والتأكيد', mappedMainStatus: 'CONFIRMED', responsibleRoles: ['SELLER', 'BUYER'], slaHours: 24 },
      { stepKey: 'payment', nameEn: 'Payment', nameAr: 'الدفع', mappedMainStatus: 'PAYMENT_PENDING', responsibleRoles: ['BUYER', 'SYSTEM'], slaHours: 24 },
      { stepKey: 'preparation', nameEn: 'Preparation & Shipping', nameAr: 'التجهيز والشحن', mappedMainStatus: 'IN_PROGRESS', responsibleRoles: ['SELLER'], slaHours: 48 },
      { stepKey: 'delivery', nameEn: 'Delivery & Return Window', nameAr: 'التوصيل ونافذة الاستبدال', mappedMainStatus: 'AWAITING_ACCEPTANCE', allowCancellation: false, responsibleRoles: ['BUYER', 'SELLER'] },
      { stepKey: 'completed', nameEn: 'Completed', nameAr: 'مكتمل', mappedMainStatus: 'COMPLETED', isTerminal: true, allowCancellation: false, responsibleRoles: ['BUYER'] },
    ],
    transitions: [
      { fromStepKey: 'request', toStepKey: 'confirmation', actionKey: 'confirm_stock', labelEn: 'Confirm Stock & Price', labelAr: 'تأكيد التوفر والسعر', allowedRoles: ['SELLER'] },
      { fromStepKey: 'confirmation', toStepKey: 'payment', actionKey: 'confirm_purchase', labelEn: 'Confirm Purchase', labelAr: 'تأكيد الشراء', allowedRoles: ['BUYER'] },
      { fromStepKey: 'payment', toStepKey: 'preparation', actionKey: 'mark_paid', labelEn: 'Confirm Payment', labelAr: 'تأكيد الدفع', allowedRoles: ['SYSTEM', 'SELLER', 'ADMIN'] },
      { fromStepKey: 'preparation', toStepKey: 'delivery', actionKey: 'mark_shipped', labelEn: 'Ship Item', labelAr: 'شحن الطلب', allowedRoles: ['SELLER'] },
      { fromStepKey: 'delivery', toStepKey: 'completed', actionKey: 'confirm_delivery', labelEn: 'Confirm Delivery', labelAr: 'تأكيد الاستلام', allowedRoles: ['BUYER'] },
    ],
  },
];

const STATUS_CONFIGS: Array<{
  statusKey: UnifiedTransactionStatus;
  labelEn: string;
  labelAr: string;
  isTerminal: boolean;
}> = [
  { statusKey: 'INITIATED', labelEn: 'Initiated', labelAr: 'مبتدأ', isTerminal: false },
  { statusKey: 'NEGOTIATING', labelEn: 'Negotiating', labelAr: 'قيد التفاوض', isTerminal: false },
  { statusKey: 'OFFER_PENDING', labelEn: 'Offer Pending', labelAr: 'بانتظار العرض', isTerminal: false },
  { statusKey: 'AGREEMENT_PENDING', labelEn: 'Agreement Pending', labelAr: 'بانتظار الاتفاق', isTerminal: false },
  { statusKey: 'CONFIRMED', labelEn: 'Confirmed', labelAr: 'مؤكد', isTerminal: false },
  { statusKey: 'PAYMENT_PENDING', labelEn: 'Payment Pending', labelAr: 'بانتظار الدفع', isTerminal: false },
  { statusKey: 'IN_PROGRESS', labelEn: 'In Progress', labelAr: 'قيد التنفيذ', isTerminal: false },
  { statusKey: 'AWAITING_ACCEPTANCE', labelEn: 'Awaiting Acceptance', labelAr: 'بانتظار تأكيد الاستلام', isTerminal: false },
  { statusKey: 'COMPLETED', labelEn: 'Completed', labelAr: 'مكتمل', isTerminal: true },
  { statusKey: 'CANCELLED', labelEn: 'Cancelled', labelAr: 'ملغي', isTerminal: true },
  { statusKey: 'DISPUTED', labelEn: 'Disputed', labelAr: 'قيد النزاع', isTerminal: false },
  { statusKey: 'EXPIRED', labelEn: 'Expired', labelAr: 'منتهي الصلاحية', isTerminal: true },
];

async function main() {
  const allDomains = DOMAIN_WORKFLOWS.map((d) => d.sectionSlug);

  for (const sc of STATUS_CONFIGS) {
    await prisma.transactionStatusConfig.upsert({
      where: { statusKey: sc.statusKey },
      create: {
        statusKey: sc.statusKey,
        labelEn: sc.labelEn,
        labelAr: sc.labelAr,
        isTerminal: sc.isTerminal,
        allowedDomains: allDomains,
        allowedRoles: ['BUYER', 'SELLER', 'ADMIN', 'SYSTEM'],
      },
      update: {},
    });
  }

  for (const wf of DOMAIN_WORKFLOWS) {
    const existing = await prisma.workflowDefinition.findUnique({
      where: { code: wf.code },
    });
    if (existing) continue;

    const def = await prisma.workflowDefinition.create({
      data: {
        code: wf.code,
        sectionSlug: wf.sectionSlug,
        transactionType: wf.transactionType,
        nameEn: wf.nameEn,
        nameAr: wf.nameAr,
        isEnabled: true,
      },
    });

    const version = await prisma.workflowVersion.create({
      data: {
        workflowDefinitionId: def.id,
        versionNumber: 1,
        status: WorkflowVersionStatus.PUBLISHED,
        changelog: 'Initial v1 domain workflow',
        publishedAt: new Date(),
        steps: {
          create: wf.steps.map((s, idx) => ({
            stepKey: s.stepKey,
            nameEn: s.nameEn,
            nameAr: s.nameAr,
            sortOrder: idx + 1,
            mappedMainStatus: s.mappedMainStatus,
            isMandatory: true,
            isTerminal: s.isTerminal ?? false,
            allowCancellation: s.allowCancellation ?? true,
            responsibleRoles: s.responsibleRoles,
            slaHours: s.slaHours,
          })),
        },
        transitions: {
          create: wf.transitions.map((t) => ({
            fromStepKey: t.fromStepKey,
            toStepKey: t.toStepKey,
            actionKey: t.actionKey,
            labelEn: t.labelEn,
            labelAr: t.labelAr,
            allowedRoles: t.allowedRoles,
          })),
        },
      },
    });

    await prisma.workflowDefinition.update({
      where: { id: def.id },
      data: { activeVersionId: version.id },
    });
  }

  console.log('Seeded 6 domain workflows and 12 transaction status configs.');
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
