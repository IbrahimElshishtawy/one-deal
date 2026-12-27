export interface StagingListingSpec {
  seedKey: string;
  sectionSlug:
    | 'real-estate'
    | 'home-appliances'
    | 'services'
    | 'building-materials'
    | 'cars'
    | 'fashion';
  categorySlug: string;
  title: string;
  description: string;
  price: number;
  listingKind: 'sale' | 'rent' | 'service';
  availableQuantity: number;
  attributes: Record<string, unknown>;
  images: string[];
}

const IMAGE_POOLS: Record<StagingListingSpec['sectionSlug'], string[]> = {
  'real-estate': [
    'https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1497366216548-37526070297c?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1500382017468-9049fed747ef?auto=format&fit=crop&w=900&q=80',
  ],
  'home-appliances': [
    'https://images.unsplash.com/photo-1584568694244-14fbdf83bd30?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1556911220-e15b29be8c8f?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1513506003901-1e6a229e2d15?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1584622650111-993a426fbf0a?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1618220179428-22790b461013?auto=format&fit=crop&w=900&q=80',
  ],
  services: [
    'https://images.unsplash.com/photo-1581578731548-c64695cc6952?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1621905251189-08b45d6a269e?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1585704032915-c3400ca199e7?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1581092160607-ee22621dd758?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1504328345606-18bbc8c9d7d1?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=900&q=80',
  ],
  'building-materials': [
    'https://images.unsplash.com/photo-1504307651254-35680f356dfd?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1589939705384-5185137a7f0f?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1562259949-e8e7689d7828?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1541888946425-d81bb19240f5?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1517581177682-a085bb7ffb15?auto=format&fit=crop&w=900&q=80',
  ],
  cars: [
    'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1503376780353-7e6692767b70?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1563720223185-11003d516935?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1617814076367-b759c7d7e738?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1489824904134-891ab64532f1?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1552519507-da3b142c6e3d?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1583121274602-3e2820c69888?auto=format&fit=crop&w=900&q=80',
  ],
  fashion: [
    'https://images.unsplash.com/photo-1441986300917-64674bd600d8?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1445205170230-053b83016050?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1483985988355-763728e1935b?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=900&q=80',
    'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?auto=format&fit=crop&w=900&q=80',
  ],
};

function pickImages(
  section: StagingListingSpec['sectionSlug'],
  idx: number,
): string[] {
  const pool = IMAGE_POOLS[section];
  return [pool[idx % pool.length], pool[(idx + 2) % pool.length]];
}

// ── 1. REAL ESTATE (100 distinct listings) ────────────────────────────────────
function buildRealEstateListings(): StagingListingSpec[] {
  const items: StagingListingSpec[] = [];
  const compounds = [
    { ar: 'مدينتي', en: 'Madinaty' },
    { ar: 'التجمع الخامس', en: 'Fifth Settlement' },
    { ar: 'الشيخ زايد', en: 'Sheikh Zayed' },
    { ar: 'العاصمة الإدارية الجديدة', en: 'New Administrative Capital' },
    { ar: 'المعادي دجلة', en: 'Maadi Degla' },
    { ar: 'الرحاب', en: 'Al Rehab' },
    { ar: 'حدائق أكتوبر', en: 'October Gardens' },
    { ar: 'الشروق', en: 'El Shorouk' },
    { ar: 'سموحة الإسكندرية', en: 'Smouha Alexandria' },
    { ar: 'مصر الجديدة', en: 'Heliopolis' },
  ];
  const finishings = ['سوبر لوكس', 'ألترا لوكس', 'نصف تشطيب', 'بدون تشطيب'];
  const ownershipTypes = ['تمليك مسجل شهر عقاري', 'عقد نهائي من المطور', 'تخصيص جهاز المدينة'];

  // 30 Apartments for Sale
  const aptViews = ['على حديقة رئيسية', 'واجهة بحرية ناصية', 'إطلالة مفتوحة على اللاندسكيب', 'فيو بانوراما على الممشى', 'بجوار النادي والخدمات'];
  for (let i = 0; i < 30; i++) {
    const loc = compounds[i % compounds.length];
    const rooms = 2 + (i % 3);
    const baths = 1 + (i % 3);
    const area = 110 + i * 7;
    const floor = 1 + (i % 9);
    const finishing = finishings[i % finishings.length];
    const furnished = i % 4 === 0;
    const ownership = ownershipTypes[i % ownershipTypes.length];
    const view = aptViews[i % aptViews.length];
    const price = area * (28000 + (i % 5) * 4500);
    items.push({
      seedKey: `re-apt-sale-${i + 1}`,
      sectionSlug: 'real-estate',
      categorySlug: 'apartments-for-sale',
      title: `شقة ${area}م² للبيع ${view} في ${loc.ar} — ${rooms} غرف (${finishing})`,
      description: `شقة سكنية مميزة بمساحة ${area} متر مربع في ${loc.ar}، تقع في الدور ${floor} وتضم ${rooms} غرف نوم و${baths} حمام وريسبشن واسع ومطبخ أمريكي، تشطيب ${finishing}، ${ownership}. تسليم فوري مع إمكانية المعاينة اليومية.\n\nEN: ${area} sqm apartment for sale in ${loc.en}, Floor ${floor}, ${rooms} bedrooms, ${baths} bathrooms, ${furnished ? 'furnished' : 'unfurnished'}.`,
      price,
      listingKind: 'sale',
      availableQuantity: 1,
      attributes: {
        rooms,
        baths,
        area_sqm: area,
        floor,
        finishing,
        furnished,
        ownership_type: ownership,
        property_type: 'شقة سكنية',
      },
      images: pickImages('real-estate', i),
    });
  }

  // 20 Apartments for Rent
  const rentalPeriods = ['شهري', 'سنوي'];
  for (let i = 0; i < 20; i++) {
    const loc = compounds[(i + 2) % compounds.length];
    const rooms = 2 + (i % 3);
    const baths = 1 + (i % 2);
    const area = 95 + i * 8;
    const floor = 2 + (i % 7);
    const furnished = i % 2 === 0;
    const period = rentalPeriods[i % rentalPeriods.length];
    const price = (furnished ? 16000 : 10500) + i * 950;
    items.push({
      seedKey: `re-apt-rent-${i + 1}`,
      sectionSlug: 'real-estate',
      categorySlug: 'apartments-for-rent',
      title: `شقة ${furnished ? 'مفروشة بالكامل' : 'قانون جديد'} ${area}م² للإيجار ${period} في ${loc.ar} — دور ${floor}`,
      description: `شقة راقية للإيجار ${period} في ${loc.ar} بمساحة ${area}م²، تتكون من ${rooms} غرف و${baths} حمام، الدور ${floor}، تشطيب ألترا لوكس${furnished ? ' ومجهزة بالتكييفات والأجهزة المنزلية الحديثة' : ' وجاهزة للسكن الفوري'}.\n\nEN: ${area} sqm ${furnished ? 'fully furnished' : 'unfurnished'} apartment for rent in ${loc.en}, ${rooms} BR, ${baths} BA.`,
      price,
      listingKind: 'rent',
      availableQuantity: 1,
      attributes: {
        rooms,
        baths,
        area_sqm: area,
        floor,
        finishing: 'ألترا لوكس',
        rental_period: period,
        furnished,
        ownership_type: 'عقد إيجار موثق',
      },
      images: pickImages('real-estate', i + 1),
    });
  }

  // 20 Villas (12 Sale + 8 Rent)
  const villaTypes = ['فيلا مستقلة ستاند ألون', 'تاون هاوس كورنر', 'توين هاوس بحديقة خاصة', 'فيلا دوبلكس بروف'];
  for (let i = 0; i < 20; i++) {
    const isSale = i < 12;
    const loc = compounds[(i + 1) % compounds.length];
    const vType = villaTypes[i % villaTypes.length];
    const rooms = 4 + (i % 3);
    const baths = 3 + (i % 3);
    const builtArea = 240 + i * 15;
    const landArea = builtArea + 90 + (i % 4) * 40;
    const hasPool = i % 2 === 0;
    const price = isSale ? 8500000 + i * 950000 : 55000 + (i - 12) * 8500;
    items.push({
      seedKey: `re-villa-${isSale ? 'sale' : 'rent'}-${i + 1}`,
      sectionSlug: 'real-estate',
      categorySlug: isSale ? 'villas-for-sale' : 'villas-for-rent',
      title: `${vType} ${builtArea}م² ${isSale ? 'للبيع' : 'للإيجار'} في ${loc.ar}${hasPool ? ' بحمام سباحة خاص' : ' بحديقة واسعة'}`,
      description: `${vType} فاخرة في كمبوند متكامل بـ ${loc.ar}، مساحة المباني ${builtArea}م² على أرض ${landArea}م²، تضم ${rooms} غرف نوم ماستر و${baths} حمام، أمن وحراسة 24 ساعة وجراج خاص.\n\nEN: Luxury ${builtArea} sqm villa on ${landArea} sqm plot in ${loc.en}, ${rooms} bedrooms, ${baths} bathrooms${hasPool ? ', private pool' : ''}.`,
      price,
      listingKind: isSale ? 'sale' : 'rent',
      availableQuantity: 1,
      attributes: {
        rooms,
        baths,
        area_sqm: builtArea,
        land_area_sqm: landArea,
        has_pool: hasPool,
        finishing: finishings[i % 2],
        ownership_type: isSale ? ownershipTypes[i % ownershipTypes.length] : 'عقد إيجار سنوي',
      },
      images: pickImages('real-estate', i + 2),
    });
  }

  // 18 Commercial Units (Shops, Offices, Clinics)
  const commTypes = ['محل تجاري', 'مكتب إداري', 'عيادة', 'صيدلية', 'مخزن'];
  for (let i = 0; i < 18; i++) {
    const loc = compounds[(i + 3) % compounds.length];
    const unitType = commTypes[i % commTypes.length];
    const isSale = i % 3 !== 0;
    const area = 45 + i * 12;
    const floor = unitType === 'محل تجاري' || unitType === 'صيدلية' ? 0 : 1 + (i % 5);
    const price = isSale ? area * 65000 : area * 650;
    items.push({
      seedKey: `re-comm-${i + 1}`,
      sectionSlug: 'real-estate',
      categorySlug: 'commercial-units',
      title: `${unitType} ${area}م² ${isSale ? 'للبيع' : 'للإيجار'} بموقع حيوي في ${loc.ar} — دور ${floor === 0 ? 'أرضي' : floor}`,
      description: `${unitType} بواجهة مميزة في مول وشارع رئيسي بـ ${loc.ar} بمساحة ${area}م²، مناسب لجميع الأنشطة التجارية والإدارية، عداد كهرباء تجاري وتكييف مركزي.\n\nEN: ${area} sqm commercial unit (${unitType}) in ${loc.en}, Floor ${floor}.`,
      price,
      listingKind: isSale ? 'sale' : 'rent',
      availableQuantity: 1,
      attributes: {
        unit_type: unitType,
        area_sqm: area,
        floor,
        finishing: i % 2 === 0 ? 'سوبر لوكس' : 'نصف تشطيب',
        ownership_type: isSale ? 'تمليك تجاري مسجل' : 'إيجار تجاري',
      },
      images: pickImages('real-estate', i + 4),
    });
  }

  // 12 Lands for Sale
  const landTypes = ['سكني', 'تجاري', 'صناعي', 'زراعي'];
  for (let i = 0; i < 12; i++) {
    const loc = compounds[(i + 5) % compounds.length];
    const landType = landTypes[i % landTypes.length];
    const area = 300 + i * 125;
    const price = area * (landType === 'تجاري' ? 22000 : landType === 'سكني' ? 14000 : 8500);
    items.push({
      seedKey: `re-land-${i + 1}`,
      sectionSlug: 'real-estate',
      categorySlug: 'lands-for-sale',
      title: `قطعة أرض ${landType} ${area}م² للبيع ناصية على شارع رئيسي في ${loc.ar}`,
      description: `قطعة أرض ${landType} مرخصة بمساحة ${area} متر مربع في ${loc.ar}، كاملة المرافق (مياه، كهرباء، صرف، غاز)، خالصة الأقساط وجاهزة للبناء الفوري.\n\nEN: ${area} sqm ${landType} land plot for sale in ${loc.en}, full utilities connected.`,
      price,
      listingKind: 'sale',
      availableQuantity: 1,
      attributes: {
        land_type: landType,
        area_sqm: area,
        ownership_type: 'تخصيص نهائي خالص الثمن',
      },
      images: pickImages('real-estate', i + 6),
    });
  }

  return items;
}

// ── 2. APPLIANCES & DECOR (100 distinct products) ─────────────────────────────
function buildAppliancesDecorListings(): StagingListingSpec[] {
  const items: StagingListingSpec[] = [];
  const conditions = ['جديد بالكرتونة', 'مستعمل بحالة الزيرو', 'مستعمل بحالة جيدة'];

  // 18 Refrigerators & Freezers
  const fridgeBrands = ['شارب (Sharp)', 'إل جي (LG)', 'سامسونج (Samsung)', 'توشيبا (Toshiba)', 'بيكو (Beko)', 'كريازي (Kiriazi)'];
  const fridgeColors = ['سيلفر إنوكس', 'أسود زجاجي', 'ستانلس ستيل', 'أبيض لؤلؤي'];
  for (let i = 0; i < 18; i++) {
    const brand = fridgeBrands[i % fridgeBrands.length];
    const cap = 320 + i * 25;
    const isFreezer = i % 4 === 3;
    const cond = conditions[i % 3 === 2 ? 1 : 0];
    const warranty = cond === 'جديد بالكرتونة' ? 5 + (i % 6) : 1;
    const model = `${isFreezer ? 'DF' : 'RF'}-${400 + i * 17}INV`;
    items.push({
      seedKey: `app-fridge-${i + 1}`,
      sectionSlug: 'home-appliances',
      categorySlug: 'refrigerators-freezers',
      title: `${isFreezer ? 'ديب فريزر رأسي نوفروست' : 'ثلاجة إنفرتر ديجيتال'} ${brand} ${cap} لتر موديل ${model} — ${fridgeColors[i % fridgeColors.length]}`,
      description: `${isFreezer ? 'ديب فريزر 7 درج نوفروست' : 'ثلاجة إنفرتر موفرة للكهرباء بتقنية البلازما كلاستر'} من ${brand} سعة ${cap} لتر، موديل ${model}، الحالة: ${cond}، بضمان ${warranty} سنوات.\n\nEN: ${brand} ${cap}L Inverter ${isFreezer ? 'Vertical Freezer' : 'Refrigerator'} (${model}), ${warranty}Y warranty.`,
      price: (isFreezer ? 21000 : 28500) + i * 1450,
      listingKind: 'sale',
      availableQuantity: cond === 'جديد بالكرتونة' ? 3 + (i % 8) : 1,
      attributes: {
        brand,
        model,
        capacity_liters: cap,
        condition: cond,
        warranty_years: warranty,
        color: fridgeColors[i % fridgeColors.length],
        inverter: true,
      },
      images: pickImages('home-appliances', i),
    });
  }

  // 16 Washing Machines & Dryers
  const washBrands = ['إل جي (LG)', 'سامسونج (Samsung)', 'زانوسي (Zanussi)', 'توشيبا (Toshiba)', 'بيكو (Beko)'];
  for (let i = 0; i < 16; i++) {
    const brand = washBrands[i % washBrands.length];
    const kg = 7 + (i % 6);
    const loading = i % 3 === 0 ? 'تحميل علوي' : 'تحميل أمامي';
    const cond = conditions[i % 4 === 3 ? 1 : 0];
    const model = `WM-${kg}0${i + 10}DD`;
    items.push({
      seedKey: `app-wash-${i + 1}`,
      sectionSlug: 'home-appliances',
      categorySlug: 'washing-machines',
      title: `غسالة أوتوماتيك ${brand} ${kg} كجم ${loading} ديجيتال إنفرتر موديل ${model}`,
      description: `غسالة ملابس ${brand} سعة ${kg} كجم (${loading}) بموتور دايركت درايف هادئ، برامج غسيل بالبخار وتعقيم، ${cond}، ضمان 5 سنوات.\n\nEN: ${brand} ${kg}kg Direct Drive Washing Machine (${model}).`,
      price: 17500 + kg * 1600 + i * 400,
      listingKind: 'sale',
      availableQuantity: cond === 'جديد بالكرتونة' ? 4 + (i % 6) : 1,
      attributes: {
        brand,
        model,
        load_capacity_kg: kg,
        loading_type: loading,
        condition: cond,
        warranty_years: 5,
      },
      images: pickImages('home-appliances', i + 1),
    });
  }

  // 14 Cookers & Ovens
  const cookerBrands = ['فريش (Fresh)', 'يونيون إير (UnionAire)', 'زانوسي (Zanussi)', 'بيكو (Beko)', 'إلبا (Elba)'];
  for (let i = 0; i < 14; i++) {
    const brand = cookerBrands[i % cookerBrands.length];
    const burners = i % 3 === 0 ? 4 : 5;
    const isBuiltin = i % 3 === 2;
    const model = `CK-${burners}B-${80 + i}`;
    items.push({
      seedKey: `app-cooker-${i + 1}`,
      sectionSlug: 'home-appliances',
      categorySlug: 'cookers-ovens',
      title: `${isBuiltin ? 'فرن ومسطح بلت إن' : `بوتاجاز ${burners} شعلة أمان كامل`} ${brand} ستانلس ستيل موديل ${model}`,
      description: `${isBuiltin ? 'طقم بلت إن إيطالي بشواية ومروحة توزيع حرارة' : `بوتاجاز ${burners} شعلة حوامل زهر وإشعال ذاتي وأمان كامل`} من ${brand}، موديل ${model}، جديد بالكرتونة بضمان الوكيل.\n\nEN: ${brand} ${burners}-burner stainless cooker (${model}), full safety.`,
      price: 13500 + burners * 1800 + i * 750,
      listingKind: 'sale',
      availableQuantity: 5 + (i % 7),
      attributes: {
        brand,
        model,
        burners_count: burners,
        condition: 'جديد بالكرتونة',
        warranty_years: 5,
      },
      images: pickImages('home-appliances', i + 2),
    });
  }

  // 16 TVs & Audio Systems
  const tvBrands = ['سامسونج (Samsung)', 'إل جي (LG)', 'سوني (Sony)', 'توشيبا (Toshiba)', 'شاومي (Xiaomi)'];
  const tvSizes = [43, 50, 55, 65, 75];
  const resolutions = ['4K Ultra HD', 'Full HD 1080p', '8K'];
  for (let i = 0; i < 16; i++) {
    const brand = tvBrands[i % tvBrands.length];
    const size = tvSizes[i % tvSizes.length];
    const res = size >= 50 ? resolutions[i % 5 === 4 ? 2 : 0] : resolutions[1];
    const model = `TV-${size}QLED-${2024 + (i % 3)}-S${i + 1}`;
    items.push({
      seedKey: `app-tv-${i + 1}`,
      sectionSlug: 'home-appliances',
      categorySlug: 'tvs-audio',
      title: `شاشة سمارت ${brand} ${size} بوصة ${res} برسيفر داخلي موديل ${model}`,
      description: `شاشة تليفزيون ذكية ${brand} مقاس ${size} بوصة بدقة ${res}، دعم HDR10+ وWi-Fi وتطبيقات البث، ريموت ماجيك صوتي، ضمان سنتين.\n\nEN: ${brand} ${size}-inch Smart TV ${res} (${model}).`,
      price: 11000 + (size - 40) * 850 + i * 350,
      listingKind: 'sale',
      availableQuantity: 3 + (i % 9),
      attributes: {
        brand,
        model,
        screen_size_inches: size,
        resolution: res,
        condition: 'جديد بالكرتونة',
        warranty_years: 2,
      },
      images: pickImages('home-appliances', i + 3),
    });
  }

  // 16 Small Kitchen Appliances
  const smallTypes = [
    { type: 'قلاية هوائية (Air Fryer)', brand: 'فيليبس (Philips)', base: 6200 },
    { type: 'ماكينة قهوة إسبراسو', brand: 'ديلونجي (DeLonghi)', base: 11500 },
    { type: 'ميكروويف', brand: 'شارب (Sharp)', base: 7400 },
    { type: 'محضر طعام وخلاط', brand: 'براون (Braun)', base: 4800 },
    { type: 'مكنسة كهربائية', brand: 'باناسونيك (Panasonic)', base: 5600 },
  ];
  for (let i = 0; i < 16; i++) {
    const st = smallTypes[i % smallTypes.length];
    const model = `KA-${200 + i * 13}`;
    items.push({
      seedKey: `app-small-${i + 1}`,
      sectionSlug: 'home-appliances',
      categorySlug: 'small-appliances',
      title: `${st.type} ${st.brand} ديجيتال ${1400 + (i % 5) * 200} وات موديل ${model}`,
      description: `${st.type} أصلية من ${st.brand} بقدرة ${1400 + (i % 5) * 200} وات، تصميم عملي موفر للوقت مع ضمان الوكيل المعتمد لمدة سنتين.\n\nEN: ${st.brand} ${st.type} (${model}), 2-year warranty.`,
      price: st.base + i * 320,
      listingKind: 'sale',
      availableQuantity: 6 + (i % 12),
      attributes: {
        product_type: st.type,
        brand: st.brand,
        model,
        power_watts: 1400 + (i % 5) * 200,
        condition: 'جديد بالكرتونة',
        warranty_years: 2,
      },
      images: pickImages('home-appliances', i + 4),
    });
  }

  // 20 Furniture, Lighting & Home Decor
  const decorCatalog = [
    { cat: 'صالون وأنتريه', name: 'ركنة مودرن حرف L قماش كتان تركي', base: 24500 },
    { cat: 'غرفة نوم كاملة', name: 'غرفة نوم مودرن خشب زان أحمر 6 قطع', base: 48000 },
    { cat: 'سفرة وترابيزة', name: 'سفرة مودرن 6 كراسي بوفيه ومراية', base: 32000 },
    { cat: 'وحدات ديكور وإضاءة', name: 'نجفة سقف LED ثلاثية الإضاءة للريسبشن', base: 4200 },
    { cat: 'وحدات ديكور وإضاءة', name: 'مرآة حائط ديكورية بإطار معدني ذهبي', base: 3100 },
    { cat: 'مطابخ ألوميتال وخشب', name: 'مطبخ مودرن بولي لاك مقاوم للرطوبة بالمتر', base: 6800 },
  ];
  const decorColors = ['رمادي فاتح', 'بيج أوف وايت', 'خشبي جوزي', 'ذهبي × أسود', 'كشمير هادئ'];
  for (let i = 0; i < 20; i++) {
    const dc = decorCatalog[i % decorCatalog.length];
    const color = decorColors[i % decorColors.length];
    items.push({
      seedKey: `app-decor-${i + 1}`,
      sectionSlug: 'home-appliances',
      categorySlug: 'furniture-decor',
      title: `${dc.name} — لون ${color} (تصميم #${i + 1})`,
      description: `${dc.name} بتشطيب فاخر وخامات طبيعية عالية الجودة بلون ${color}، مناسب لغرف المعيشة والنوم الحديثة مع إمكانية التوصيل والتركيب.\n\nEN: Modern ${dc.cat} piece in ${color}, premium Egyptian craftsmanship.`,
      price: dc.base + (i % 5) * 1800,
      listingKind: 'sale',
      availableQuantity: 2 + (i % 10),
      attributes: {
        furniture_category: dc.cat,
        color,
        material: 'خشب زان روماني + خامات مستوردة',
        condition: 'جديد بالكرتونة',
        warranty_years: 3,
      },
      images: pickImages('home-appliances', i + 5),
    });
  }

  return items;
}

// ── 3. SERVICES (100 distinct services) ───────────────────────────────────────
function buildServicesListings(): StagingListingSpec[] {
  const items: StagingListingSpec[] = [];
  const coverages = [
    ['القاهرة الجديدة', 'مدينة نصر', 'مصر الجديدة'],
    ['الشيخ زايد', '6 أكتوبر', 'المهندسين'],
    ['المعادي', 'المقطم', 'وسط البلد'],
    ['الإسكندرية', 'الساحل الشمالي'],
    ['جميع محافظات مصر'],
  ];

  // 18 AC Maintenance
  const acTypes = ['صيانة دورية وشحن فريون', 'فك وتركيب ونقل', 'إصلاح أعطال كمبروسر', 'تأسيس مواسير نحاس'];
  const acModels = ['سعر ثابت للمعاينة', 'تسعير بالقطعة', 'بالمتر الطولي'];
  for (let i = 0; i < 18; i++) {
    const st = acTypes[i % acTypes.length];
    const pm = acModels[i % acModels.length];
    const cov = coverages[i % coverages.length];
    items.push({
      seedKey: `srv-ac-${i + 1}`,
      sectionSlug: 'services',
      categorySlug: 'ac-maintenance',
      title: `خدمة ${st} للتكييفات السبليت والمركزي — باقة #${i + 1} (${cov[0]})`,
      description: `فنيون متخصصون لتقديم خدمة ${st} لجميع ماركات التكييفات مع فحص ضغط الفريون وتنظيف الوحدة الداخلية والخارجية بضمان 6 شهور. مدة التنفيذ: نفس اليوم.\n\nEN: Certified HVAC ${st} service covering ${cov.join(', ')}.`,
      price: 450 + i * 85,
      listingKind: 'service',
      availableQuantity: 50,
      attributes: {
        service_type: st,
        pricing_model: pm,
        experience_years: 4 + (i % 12),
        coverage_areas: cov,
        execution_duration: 'نفس اليوم (2-4 ساعات)',
      },
      images: pickImages('services', i),
    });
  }

  // 18 Interior Design & Finishing (includes interior design, finishing, cleaning, photography, programming/IT)
  const idPackages = ['تشطيب كامل على المفتاح', 'تصميم معماري 3D فقط', 'تعديل ديكورات وغرف', 'إشراف هندسي'];
  const specializedServices = [
    'تصميم داخلي 3D لشقة سكنية مودرن',
    'تشطيب سوبر لوكس على المفتاح بإشراف هندسي',
    'تنظيف عميق وتعقيم شقق وفلل بعد التشطيب',
    'تطوير تطبيقات موبايل Flutter ومواقع إلكترونية للشركات',
    'تصوير فوتوغرافي وفيديو احترافي للمنتجات والعقارات',
    'إدارة وتشغيل أنظمة ERP وبرمجة حلول الأعمال',
  ];
  for (let i = 0; i < 18; i++) {
    const pkg = idPackages[i % idPackages.length];
    const label = specializedServices[i % specializedServices.length];
    const cov = coverages[i % coverages.length];
    const meterPrice = 2800 + i * 250;
    items.push({
      seedKey: `srv-design-${i + 1}`,
      sectionSlug: 'services',
      categorySlug: 'interior-design-finishing',
      title: `${label} — ${cov[0]} (عرض #${i + 1})`,
      description: `نقدم خدمة ${label} بأعلى معايير الجودة والالتزام بالجدول الزمني، مع معاينة مجانية ومقايسة تفصيلية واضحة قبل التنفيذ.\n\nEN: Professional ${label} service in ${cov.join(', ')}.`,
      price: meterPrice,
      listingKind: 'service',
      availableQuantity: 30,
      attributes: {
        package_type: pkg,
        meter_price_start: meterPrice,
        pricing_model: 'حسب المقايسة / بالمتر',
        coverage_areas: cov,
        execution_duration: '7 إلى 45 يوم حسب المشروع',
      },
      images: pickImages('services', i + 1),
    });
  }

  // 16 Electrical Services
  const elecTypes = ['تأسيس كهرباء شقق وفلل', 'صيانة أعطال ولوحات', 'تركيب نجف وإضاءات ليد'];
  for (let i = 0; i < 16; i++) {
    const st = elecTypes[i % elecTypes.length];
    const cov = coverages[i % coverages.length];
    items.push({
      seedKey: `srv-elec-${i + 1}`,
      sectionSlug: 'services',
      categorySlug: 'electrical-services',
      title: `${st} وتركيب لوحات سمارت هوم — ${cov[0]} (#${i + 1})`,
      description: `مهندسون وفنيو كهرباء معتمدون لـ ${st}، فحص الأحمال والماس الكهربائي، وتركيب قواطع الحماية ومفاتيح الإضاءة الذكية.\n\nEN: Licensed electrical service: ${st} in ${cov.join(', ')}.`,
      price: 350 + i * 75,
      listingKind: 'service',
      availableQuantity: 40,
      attributes: {
        service_type: st,
        pricing_model: 'بالزيارة / بالنقطة',
        coverage_areas: cov,
        execution_duration: 'خلال 24 ساعة',
      },
      images: pickImages('services', i + 2),
    });
  }

  // 16 Plumbing Services
  const plumbTypes = ['تأسيس سباكة جديد', 'صيانة تسريبات وخلاطات', 'تركيب سخانات وفلاتر'];
  for (let i = 0; i < 16; i++) {
    const st = plumbTypes[i % plumbTypes.length];
    const cov = coverages[i % coverages.length];
    items.push({
      seedKey: `srv-plumb-${i + 1}`,
      sectionSlug: 'services',
      categorySlug: 'plumbing-services',
      title: `${st} وكشف التسربات بأجهزة إلكترونية — ${cov[0]} (#${i + 1})`,
      description: `فريق سباكة محترف لخدمة ${st}، معالجة تسربات المياه بدون تكسير، وتركيب فلاتر وسخانات ومواتير مياه بضمان على الصنعة.\n\nEN: Professional plumbing service: ${st} in ${cov.join(', ')}.`,
      price: 400 + i * 65,
      listingKind: 'service',
      availableQuantity: 40,
      attributes: {
        service_type: st,
        pricing_model: 'سعر ثابت للمعاينة والإصلاح',
        coverage_areas: cov,
        execution_duration: 'نفس اليوم',
      },
      images: pickImages('services', i + 3),
    });
  }

  // 16 Carpentry & Furniture Fitting
  const carpTypes = ['فك وتركيب غرف نوم ومطابخ', 'تصنيع أثاث عمولة', 'صيانة أبواب وشبابيك'];
  for (let i = 0; i < 16; i++) {
    const st = carpTypes[i % carpTypes.length];
    const cov = coverages[i % coverages.length];
    items.push({
      seedKey: `srv-carp-${i + 1}`,
      sectionSlug: 'services',
      categorySlug: 'carpentry-furniture',
      title: `${st} بمهارة عالية ومواعيد دقيقة — ${cov[0]} (#${i + 1})`,
      description: `ورشة نجارة متكاملة لتقديم خدمة ${st} لجميع أنواع الأثاث المودرن والكلاسيك والمطابخ، استخدام مفصلات واكسسوارات إيطالي.\n\nEN: Expert carpentry service: ${st} in ${cov.join(', ')}.`,
      price: 600 + i * 110,
      listingKind: 'service',
      availableQuantity: 30,
      attributes: {
        service_type: st,
        pricing_model: 'بالقطعة / باليوم',
        coverage_areas: cov,
        execution_duration: '1 إلى 5 أيام',
      },
      images: pickImages('services', i + 4),
    });
  }

  // 16 Moving & Transport
  for (let i = 0; i < 16; i++) {
    const cov = coverages[i % coverages.length];
    const hasWinch = i % 2 === 0;
    const packing = i % 3 !== 0;
    items.push({
      seedKey: `srv-move-${i + 1}`,
      sectionSlug: 'services',
      categorySlug: 'moving-transport',
      title: `نقل عفش ومعدات شركات بسيارات مغلقة${hasWinch ? ' + ونش هيدروليكي' : ''} — ${cov[0]} (#${i + 1})`,
      description: `خدمة نقل أثاث ومكاتب آمنة بسيارات مجهزة وعمالة مدربة${packing ? ' شاملة التغليف بالبابلز والكراتين' : ''}${hasWinch ? ' مع ونش رفع حتى الدور 15' : ''}.\n\nEN: Safe furniture & office moving service in ${cov.join(', ')}.`,
      price: 1800 + i * 220,
      listingKind: 'service',
      availableQuantity: 25,
      attributes: {
        has_winch: hasWinch,
        packing_included: packing,
        pricing_model: 'بالنقلة',
        coverage_areas: cov,
        execution_duration: 'يوم واحد',
      },
      images: pickImages('services', i + 5),
    });
  }

  return items;
}

// ── 4. BUILDING MATERIALS (100 distinct products) ─────────────────────────────
function buildBuildingMaterialsListings(): StagingListingSpec[] {
  const items: StagingListingSpec[] = [];

  // 17 Steel Rebar
  const steelBrands = ['حديد عز', 'حديد بشاي', 'حديد السويس', 'حديد المصريين', 'حديد المراكبي'];
  const diameters = [10, 12, 16, 18, 22];
  for (let i = 0; i < 17; i++) {
    const brand = steelBrands[i % steelBrands.length];
    const mm = diameters[i % diameters.length];
    items.push({
      seedKey: `bm-steel-${i + 1}`,
      sectionSlug: 'building-materials',
      categorySlug: 'steel-rebar',
      title: `حديد تسليح ${brand} قطر ${mm} مم رتبة B500DWR — توريد مباشر للموقع (#${i + 1})`,
      description: `حديد تسليح مطابق للمواصفات القياسية المصرية من مصنع ${brand} بقطر ${mm} مم، شهادة جودة واختبار شد مع التوصيل السريع لجميع المواقع.\n\nEN: ${brand} Steel Rebar ${mm}mm Grade B500DWR, direct factory delivery.`,
      price: 38200 + (i % 5) * 450,
      listingKind: 'sale',
      availableQuantity: 20 + i * 5,
      attributes: {
        brand,
        grade: 'B500DWR',
        diameter_mm: mm,
        unit_of_measure: 'طن',
        min_order_tons: 1 + (i % 5),
      },
      images: pickImages('building-materials', i),
    });
  }

  // 17 Cement & Gypsum
  const cementBrands = ['أسمنت لافارج', 'أسمنت السويدي', 'أسمنت بني سويف', 'أسمنت سيناء', 'جبس سيناء'];
  const cementTypes = ['بورتلاندي عادي 42.5', 'مقاوم للكبريتات', 'أبيض', 'جبس تشطيب'];
  const cementUnits = ['طن معبأ', 'شيكارة 50 كجم', 'طن سائب'];
  for (let i = 0; i < 17; i++) {
    const brand = cementBrands[i % cementBrands.length];
    const cType = cementTypes[i % cementTypes.length];
    const unit = cementUnits[i % cementUnits.length];
    const price = unit === 'شيكارة 50 كجم' ? 145 + (i % 4) * 15 : 2750 + (i % 5) * 180;
    items.push({
      seedKey: `bm-cement-${i + 1}`,
      sectionSlug: 'building-materials',
      categorySlug: 'cement-gypsum',
      title: `${brand} — ${cType} (${unit}) توريد فوري (#${i + 1})`,
      description: `${brand} نوع ${cType} إنتاج حديث بدرجة نعومة ومقاومة عالية، متاح بالـ ${unit} مع خصم للكميات والمقاولين.\n\nEN: ${brand} ${cType} sold per ${unit}.`,
      price,
      listingKind: 'sale',
      availableQuantity: 100 + i * 25,
      attributes: {
        brand,
        cement_type: cType,
        unit_of_measure: unit,
      },
      images: pickImages('building-materials', i + 1),
    });
  }

  // 17 Bricks, Blocks, Ceramic & Timber
  const brickTypes = ['طوب أحمر طفلي', 'طوب أسمنتي مصمت', 'طوب أسمنتي مفرغ', 'طوب خفيف إيتونج'];
  const brickDims = ['25×12×6 سم', '25×12×13 سم', '40×20×20 سم', '60×20×15 سم'];
  for (let i = 0; i < 17; i++) {
    const bType = brickTypes[i % brickTypes.length];
    const dims = brickDims[i % brickDims.length];
    items.push({
      seedKey: `bm-bricks-${i + 1}`,
      sectionSlug: 'building-materials',
      categorySlug: 'bricks-blocks',
      title: `${bType} فرز أول مقاس ${dims} — سعر الألف طوبة (#${i + 1})`,
      description: `${bType} عالي الصلابة ومقاوم للرطوبة والحرارة بمقاس ${dims}، مثالي لأعمال المباني والقواطيع، توصيل مباشر بونش التفريغ.\n\nEN: First-grade ${bType} (${dims}), priced per 1,000 units.`,
      price: 1950 + i * 160,
      listingKind: 'sale',
      availableQuantity: 50 + i * 10,
      attributes: {
        brick_type: bType,
        dimensions: dims,
        unit_of_measure: 'ألف طوبة',
      },
      images: pickImages('building-materials', i + 2),
    });
  }

  // 17 Electrical Supplies
  const elecBrands = ['السويدي إلكتريك', 'شنايدر إلكتريك', 'ABB', 'فينوس', 'باناسونيك'];
  const elecItems = ['كابلات نحاس', 'أسلاك معزولة', 'قواطع تيار', 'لوحات توزيع', 'مفاتيح وأفياش'];
  for (let i = 0; i < 17; i++) {
    const brand = elecBrands[i % elecBrands.length];
    const itemType = elecItems[i % elecItems.length];
    items.push({
      seedKey: `bm-elec-${i + 1}`,
      sectionSlug: 'building-materials',
      categorySlug: 'electrical-supplies',
      title: `${itemType} أصلية ${brand} معتمدة للمشاريع — عبوة #${i + 1}`,
      description: `${itemType} أصلية 100% من ${brand} مطابقة لمعايير الأمان الدولية، مناسبة لتأسيس الشقق والفلل والمباني الإدارية.\n\nEN: Genuine ${brand} ${itemType} for residential & commercial projects.`,
      price: 850 + i * 240,
      listingKind: 'sale',
      availableQuantity: 40 + i * 6,
      attributes: {
        brand,
        item_type: itemType,
        unit_of_measure: 'لفة / قطعة',
      },
      images: pickImages('building-materials', i + 3),
    });
  }

  // 16 Plumbing Pipes & Sanitary Ware
  const pipeBrands = ['الشريف للبلاستيك', 'باننجر الألمانية', 'الأهرام للسباكة', 'بي في سي'];
  const pipeMats = ['بولي بروبلين (PPR)', 'PVC', 'UPVC', 'حديد مجلفن'];
  for (let i = 0; i < 16; i++) {
    const brand = pipeBrands[i % pipeBrands.length];
    const mat = pipeMats[i % pipeMats.length];
    items.push({
      seedKey: `bm-plumb-${i + 1}`,
      sectionSlug: 'building-materials',
      categorySlug: 'plumbing-pipes',
      title: `مواسير وقطع سباكة ${brand} خامة ${mat} ضغط عالي (#${i + 1})`,
      description: `مواسير تغذية وصرف صحي من ${brand} بخامة ${mat} مقاومة للحرارة والضغط العالي مع ضمان 20 سنة من المصنع.\n\nEN: ${brand} ${mat} high-pressure plumbing pipes & fittings.`,
      price: 420 + i * 115,
      listingKind: 'sale',
      availableQuantity: 80 + i * 8,
      attributes: {
        brand,
        pipe_material: mat,
        unit_of_measure: 'عود 4 متر / طقم',
      },
      images: pickImages('building-materials', i + 4),
    });
  }

  // 16 Paints, Coatings & Waterproofing Insulation
  const paintBrands = ['جوتن (Jotun)', 'سايبس (Sipes)', 'جي ال سي (GLC)', 'كابسي (Kapci)', 'باكين'];
  const finishes = ['بلاستيك مط', 'بلاستيك نصف لمعة', 'زيت لامع', 'معجون جاهز', 'عازل مائي'];
  for (let i = 0; i < 16; i++) {
    const brand = paintBrands[i % paintBrands.length];
    const finish = finishes[i % finishes.length];
    items.push({
      seedKey: `bm-paint-${i + 1}`,
      sectionSlug: 'building-materials',
      categorySlug: 'paints-coatings',
      title: `دهان ${finish} ${brand} جردل 9 لتر تغطية فائقة — كود #${i + 1}`,
      description: `${finish} أصلي من ${brand} قابل للغسيل ومقاوم للعوامل الجوية، متوفر بتلوين كمبيوتر فوري لجميع درجات الألوان.\n\nEN: ${brand} ${finish} 9L bucket, washable high-coverage formula.`,
      price: 1100 + i * 140,
      listingKind: 'sale',
      availableQuantity: 35 + i * 5,
      attributes: {
        brand,
        finish_type: finish,
        unit_of_measure: 'جردل 9 لتر',
      },
      images: pickImages('building-materials', i + 5),
    });
  }

  return items;
}

// ── 5. CARS (100 distinct automotive listings) ────────────────────────────────
function buildCarsListings(): StagingListingSpec[] {
  const items: StagingListingSpec[] = [];

  // 70 Cars for Sale (Sedan, SUV, Hatchback, Family, Economy, New & Used)
  const carCatalog = [
    { brand: 'تويوتا', model: 'كورولا', body: 'سيدان', cc: 1600, base: 1150000 },
    { brand: 'تويوتا', model: 'فورتشنر', body: 'SUV', cc: 2700, base: 2900000 },
    { brand: 'هيونداي', model: 'توسان', body: 'SUV', cc: 1600, base: 1850000 },
    { brand: 'هيونداي', model: 'إلنترا CN7', body: 'سيدان', cc: 1600, base: 1320000 },
    { brand: 'كيا', model: 'سبورتاج', body: 'SUV', cc: 1600, base: 1950000 },
    { brand: 'كيا', model: 'سيراتو', body: 'سيدان', cc: 1600, base: 1200000 },
    { brand: 'نيسان', model: 'صني', body: 'اقتصادية', cc: 1500, base: 680000 },
    { brand: 'نيسان', model: 'قشقاي', body: 'SUV', cc: 1300, base: 1550000 },
    { brand: 'إم جي (MG)', model: 'ZS', body: 'SUV', cc: 1500, base: 1050000 },
    { brand: 'إم جي (MG)', model: 'MG 5', body: 'اقتصادية', cc: 1500, base: 860000 },
    { brand: 'شيري', model: 'تيجو 7 برو', body: 'عائلية', cc: 1500, base: 1250000 },
    { brand: 'شيري', model: 'أريزو 5', body: 'اقتصادية', cc: 1500, base: 640000 },
    { brand: 'مرسيدس بنز', model: 'C180 AMG', body: 'سيدان', cc: 1500, base: 3600000 },
    { brand: 'بي إم دبليو', model: '320i M-Sport', body: 'سيدان', cc: 2000, base: 3450000 },
    { brand: 'تويوتا', model: 'ياريس هاتشباك', body: 'هاتشباك', cc: 1500, base: 920000 },
  ];
  const carColors = ['أبيض لؤلؤي', 'أسود ميتاليك', 'فضي', 'رمادي داكن', 'أزرق بترولي', 'أحمر نبيتي'];
  const fuels = ['بنزين', 'هايبرد', 'كهرباء بالكامل'];
  const conditions = ['جديدة تماماً', 'مستعملة فابريكا', 'مستعملة بحالة جيدة'];

  for (let i = 0; i < 70; i++) {
    const c = carCatalog[i % carCatalog.length];
    const year = 2019 + (i % 8);
    const cond = year >= 2025 ? conditions[0] : conditions[1 + (i % 2)];
    const mileage = cond === 'جديدة تماماً' ? 0 : 12000 + (i % 15) * 9500;
    const trans = i % 9 === 0 ? 'مانيوال' : 'أوتوماتيك';
    const fuel = fuels[i % 8 === 0 ? 1 : 0];
    const color = carColors[i % carColors.length];
    const price = c.base + (year - 2022) * 85000 + (i % 4) * 25000;
    const trims = ['فئة أولى', 'هاي لاين', 'توب لاين', 'سبورت لاين', 'إكسكلوسيف'];
    const trim = trims[Math.floor(i / 15) % trims.length];
    items.push({
      seedKey: `car-sale-${i + 1}`,
      sectionSlug: 'cars',
      categorySlug: 'cars-for-sale',
      title: `${c.brand} ${c.model} ${year} ${trim} (${c.body}) — ${cond} لون ${color}`,
      description: `سيارة ${c.brand} ${c.model} موديل ${year} فئة ${c.body}، موتور ${c.cc} سي سي، ناقل حركة ${trans}، وقود ${fuel}، عداد ${mileage.toLocaleString('en-US')} كم، ${cond}، صيانات توكيل منتظمة ورخصة سارية.\n\nEN: ${year} ${c.brand} ${c.model} (${c.body}), ${c.cc}cc, ${trans}, ${mileage} km.`,
      price: Math.max(450000, price),
      listingKind: 'sale',
      availableQuantity: 1,
      attributes: {
        brand: c.brand,
        model: c.model,
        year,
        mileage_km: mileage,
        transmission: trans,
        fuel_type: fuel,
        condition: cond,
        engine_cc: c.cc,
        body_type: c.body,
        color,
      },
      images: pickImages('cars', i),
    });
  }

  // 10 Cars for Rent
  const rentPeriods = ['يومي', 'شهري', 'بسائق', 'بدون سائق'];
  for (let i = 0; i < 10; i++) {
    const c = carCatalog[i % 10];
    const rp = rentPeriods[i % rentPeriods.length];
    items.push({
      seedKey: `car-rent-${i + 1}`,
      sectionSlug: 'cars',
      categorySlug: 'cars-for-rent',
      title: `إيجار ${c.brand} ${c.model} 2025 (${rp}) — تسليم فوري بالمطار أو المنزل`,
      description: `سيارة ${c.brand} ${c.model} موديل 2025 للإيجار (${rp}) بحالة الزيرو، تأمين شامل وصيانة دورية كاملة.\n\nEN: 2025 ${c.brand} ${c.model} for rent (${rp}).`,
      price: rp === 'شهري' ? 28000 + i * 2500 : 1200 + i * 180,
      listingKind: 'rent',
      availableQuantity: 3,
      attributes: {
        brand: c.brand,
        model: c.model,
        year: 2025,
        rental_rate_period: rp,
        transmission: 'أوتوماتيك',
      },
      images: pickImages('cars', i + 1),
    });
  }

  // 8 Motorcycles
  const motoBrands = ['هوندا', 'بينيللي', 'حلاوة', 'دايون', 'فيسبا إيطالي', 'ياماها'];
  for (let i = 0; i < 8; i++) {
    const brand = motoBrands[i % motoBrands.length];
    const cc = 150 + (i % 4) * 50;
    items.push({
      seedKey: `car-moto-${i + 1}`,
      sectionSlug: 'cars',
      categorySlug: 'motorcycles',
      title: `دراجة نارية / سكوتر ${brand} ${cc} سي سي موديل ${2023 + (i % 3)} — حالة ممتازة`,
      description: `${brand} سعة محرك ${cc} سي سي، اقتصادي في البنزين، فرامل ABS وإضاءة LED كاملة، جاهز للترخيص.\n\nEN: ${brand} ${cc}cc motorcycle/scooter.`,
      price: 42000 + i * 9500,
      listingKind: 'sale',
      availableQuantity: 2,
      attributes: {
        brand,
        engine_cc: cc,
        year: 2023 + (i % 3),
      },
      images: pickImages('cars', i + 2),
    });
  }

  // 7 Auto Parts
  const partTypes = ['إطارات وجنوط', 'بطاريات سيارات', 'تيل وفرامل', 'فلاتر وزيوت', 'إكسسوارات وشاشات'];
  for (let i = 0; i < 7; i++) {
    const pt = partTypes[i % partTypes.length];
    items.push({
      seedKey: `car-part-${i + 1}`,
      sectionSlug: 'cars',
      categorySlug: 'auto-parts',
      title: `${pt} أصلية للسيارات الياباني والكوري — ضمان معتمد (#${i + 1})`,
      description: `${pt} أصلية مستوردة عالية الاعتمادية متوافقة مع أغلب موديلات تويوتا وهيونداي وكيا ونيسان مع خدمة التركيب.\n\nEN: Genuine ${pt} with warranty.`,
      price: 2400 + i * 950,
      listingKind: 'sale',
      availableQuantity: 15,
      attributes: {
        part_type: pt,
        condition: 'جديد بالكرتونة',
      },
      images: pickImages('cars', i + 3),
    });
  }

  // 5 Heavy Trucks
  const truckTypes = ['جامبو ونقل خفيف', 'تريلا ومقطورة', 'لودر وحفار', 'ونش ورافعة'];
  for (let i = 0; i < 5; i++) {
    const vt = truckTypes[i % truckTypes.length];
    items.push({
      seedKey: `car-truck-${i + 1}`,
      sectionSlug: 'cars',
      categorySlug: 'heavy-trucks',
      title: `${vt} شيفروليه / مرسيدس موديل ${2021 + i} جاهزة للعمل الفوري`,
      description: `${vt} بحالة ممتازة، محرك ديزل قوي وصندوق مجهز، رخصة نقل سارية وفحص كامل.\n\nEN: Commercial ${vt} ready for immediate operation.`,
      price: 1450000 + i * 380000,
      listingKind: 'sale',
      availableQuantity: 1,
      attributes: {
        vehicle_type: vt,
        year: 2021 + i,
      },
      images: pickImages('cars', i + 4),
    });
  }

  return items;
}

// ── 6. FASHION (100 distinct products) ────────────────────────────────────────
function buildFashionListings(): StagingListingSpec[] {
  const items: StagingListingSpec[] = [];
  const colors = ['أسود', 'كحلي', 'أبيض', 'بيج', 'زيتي', 'رمادي', 'نبيتي'];
  const materials = ['قطن مصري 100%', 'كتان طبيعي', 'صوف إيطالي', 'دينيم تركي', 'جلد طبيعي', 'بوليستر رياضي'];

  // 24 Men's Clothing
  const menTypes = ['بدل ورسمي', 'قمصان وتيشيرتات', 'بناطيل جينز وقماش', 'جواكت ومعاطف'];
  const menBrands = ['زارا (Zara)', 'كونكريت (Concrete)', 'تاون تيم', 'نايكي (Nike)', 'أديداس (Adidas)'];
  const sizes = ['S', 'M', 'L', 'XL', '2XL', '3XL'];
  for (let i = 0; i < 24; i++) {
    const ct = menTypes[i % menTypes.length];
    const brand = menBrands[i % menBrands.length];
    const size = sizes[i % sizes.length];
    const color = colors[i % colors.length];
    const mat = materials[i % 4];
    items.push({
      seedKey: `fash-men-${i + 1}`,
      sectionSlug: 'fashion',
      categorySlug: 'mens-clothing',
      title: `${ct} رجالي ${brand} مقاس ${size} لون ${color} — خامة ${mat} (#${i + 1})`,
      description: `قطعة أزياء رجالي أنيقة (${ct}) من ${brand} بخامة ${mat} مريحة وعملية، مقاس ${size}، لون ${color}، جديد بالتاق الأصلي.\n\nEN: Men's ${ct} by ${brand}, Size ${size}, ${color}.`,
      price: 650 + (i % 6) * 420,
      listingKind: 'sale',
      availableQuantity: 8 + (i % 15),
      attributes: {
        clothing_type: ct,
        size,
        brand,
        color,
        material: mat,
        target_gender: 'رجالي',
        condition: 'جديد بالتاق',
      },
      images: pickImages('fashion', i),
    });
  }

  // 24 Women's Clothing
  const womenTypes = ['عبايات وإسدالات', 'فساتين وسواريه', 'بلوزات وشميزات', 'بدل فورمال', 'جواكت وترينجات'];
  const womenBrands = ['مانجو (Mango)', 'زارا (Zara)', 'ديفاكتو (DeFacto)', 'إل سي وايكيكي', 'أديداس (Adidas)'];
  for (let i = 0; i < 24; i++) {
    const ct = womenTypes[i % womenTypes.length];
    const brand = womenBrands[i % womenBrands.length];
    const size = sizes[i % 5];
    const color = colors[(i + 2) % colors.length];
    const mat = materials[i % 4];
    items.push({
      seedKey: `fash-women-${i + 1}`,
      sectionSlug: 'fashion',
      categorySlug: 'womens-clothing',
      title: `${ct} حريمي ${brand} مقاس ${size} لون ${color} — كولكشن جديد (#${i + 1})`,
      description: `${ct} حريمي بتصميم عصري من ${brand} بخامة ${mat} ناعمة وجودة تفصيل ممتازة، مقاس ${size}، لون ${color}.\n\nEN: Women's ${ct} by ${brand}, Size ${size}, ${color}.`,
      price: 780 + (i % 6) * 480,
      listingKind: 'sale',
      availableQuantity: 10 + (i % 12),
      attributes: {
        clothing_type: ct,
        size,
        brand,
        color,
        material: mat,
        target_gender: 'حريمي',
        condition: 'جديد بالتاق',
      },
      images: pickImages('fashion', i + 1),
    });
  }

  // 16 Kids Clothing
  const ageGroups = ['حديثي الولادة (0-12 شهر)', 'أطفال (1-5 سنوات)', 'أطفال (6-12 سنة)', 'محير ولادي وبناتي'];
  for (let i = 0; i < 16; i++) {
    const ag = ageGroups[i % ageGroups.length];
    const color = colors[(i + 3) % colors.length];
    items.push({
      seedKey: `fash-kids-${i + 1}`,
      sectionSlug: 'fashion',
      categorySlug: 'kids-clothing',
      title: `طقم أطفال قطن مصري فاخر (${ag}) لون ${color} — موديل #${i + 1}`,
      description: `طقم ملابس أطفال مريح وآمن على البشرة لفئة ${ag} من قطن مصري صافي 100% بألوان ثابتة مع الغسيل.\n\nEN: 100% Egyptian cotton kids outfit for ${ag}.`,
      price: 380 + i * 55,
      listingKind: 'sale',
      availableQuantity: 12 + (i % 10),
      attributes: {
        age_group: ag,
        color,
        material: 'قطن مصري 100%',
        brand: 'كوتونيل كيدز / إتش آند إم',
        target_gender: 'أطفال',
        condition: 'جديد بالتاق',
      },
      images: pickImages('fashion', i + 2),
    });
  }

  // 20 Shoes & Bags
  const shoeMats = ['جلد طبيعي', 'جلد صناعي', 'قماش وسبورت'];
  const shoeBrands = ['نايكي (Nike)', 'أديداس (Adidas)', 'سكيتشرز (Skechers)', 'كلاركس (Clarks)', 'مايكل كورس'];
  for (let i = 0; i < 20; i++) {
    const isBag = i % 3 === 2;
    const brand = shoeBrands[i % shoeBrands.length];
    const mat = shoeMats[i % shoeMats.length];
    const shoeSize = 37 + (i % 9);
    const color = colors[i % colors.length];
    items.push({
      seedKey: `fash-shoe-${i + 1}`,
      sectionSlug: 'fashion',
      categorySlug: 'shoes-footwear',
      title: isBag
        ? `حقيبة ${mat} أنيقة ${brand} لون ${color} — تصميم عملي (#${i + 1})`
        : `حذاء ${mat} ${brand} مقاس ${shoeSize} لون ${color} — مريح للمشي والرياضة (#${i + 1})`,
      description: isBag
        ? `حقيبة يومية فاخرة من ${brand} بخامة ${mat} وجيوب تنظيم متعددة، لون ${color}.\n\nEN: ${brand} ${mat} bag in ${color}.`
        : `حذاء أصلي من ${brand} مقاس ${shoeSize} بخامة ${mat} ونعل طبي مريح للاستخدام اليومي والرياضي.\n\nEN: ${brand} ${mat} footwear, EU Size ${shoeSize}.`,
      price: 950 + i * 165,
      listingKind: 'sale',
      availableQuantity: 6 + (i % 14),
      attributes: {
        shoe_size: isBag ? undefined : shoeSize,
        material: mat,
        brand,
        color,
        target_gender: i % 2 === 0 ? 'رجالي' : 'حريمي',
        condition: 'جديد بالتاق',
      },
      images: pickImages('fashion', i + 3),
    });
  }

  // 16 Watches & Accessories
  const accTypes = ['ساعات رجالي كلاسيك', 'ساعات سمارت', 'نظارات شمسية أصلية', 'محافظ وأحزمة جلد', 'فضة ومجوهرات'];
  const accBrands = ['كاسيو (Casio)', 'راي بان (Ray-Ban)', 'تيسو (Tissot)', 'فوسيل (Fossil)', 'أبل ووتش'];
  for (let i = 0; i < 16; i++) {
    const it = accTypes[i % accTypes.length];
    const brand = accBrands[i % accBrands.length];
    const color = colors[(i + 1) % colors.length];
    items.push({
      seedKey: `fash-acc-${i + 1}`,
      sectionSlug: 'fashion',
      categorySlug: 'watches-accessories',
      title: `${it} ${brand} لون ${color} — بالعلبة والضمان (#${i + 1})`,
      description: `${it} أصلية من ${brand} بتصميم راقٍ ولون ${color}، مثالية للاستخدام اليومي أو كهدية فاخرة.\n\nEN: Original ${brand} ${it} in ${color}.`,
      price: 1200 + i * 310,
      listingKind: 'sale',
      availableQuantity: 5 + (i % 10),
      attributes: {
        item_type: it,
        brand,
        color,
        material: 'ستانلس ستيل / جلد طبيعي',
        target_gender: i % 2 === 0 ? 'رجالي' : 'حريمي',
        condition: 'جديد بالتاق',
      },
      images: pickImages('fashion', i + 4),
    });
  }

  return items;
}

export function generateAll600StagingListings(): StagingListingSpec[] {
  const all = [
    ...buildRealEstateListings(),
    ...buildAppliancesDecorListings(),
    ...buildServicesListings(),
    ...buildBuildingMaterialsListings(),
    ...buildCarsListings(),
    ...buildFashionListings(),
  ];
  return all;
}
