# DEAL ONE — CATEGORY-TO-FILTER MATRIX

> **Source of Truth**: Live PostgreSQL `marketspace` database (`categories`, `category_fields`, `listings` — 105 categories, 1,034 listings across 6 active main verticals) and `backend/prisma/seeds/taxonomy-data.ts` + `seed-global-home-categories.ts`.

---

## 1. Universal Filter Engine (Context-Aware Across Categories)

Universal filters are served dynamically by `GET /api/v1/filters/config` and only enabled when relevant for the active category:

| Filter Key | Control Type | Data Type | Operators | Notes |
|---|---|---|---|---|
| `price` | `price_range` | `number` | `between`, `gte`, `lte`, `eq` | Supports min, max, exact, slider, `negotiable`, `freeOnly`, `currency` (`EGP`, `SAR`, `AED`, `USD`) |
| `location` | `location_selector` | `object` | `eq`, `in` | `country`, `governorateId`, `cityId`, `areaId`, `districtName`, optional `lat`/`lng`/`radiusKm` (GPS not required) |
| `listingKind` | `single_select` | `string` | `eq`, `in` | Scoped per vertical (e.g. `sale`/`rent` for Real Estate & Cars; `service` for Services; `product` for Materials/Appliances/Fashion) |
| `condition` | `single_select` | `string` | `eq`, `in` | `NEW`, `USED`, `REFURBISHED` — hidden for Services & Land |
| `availabilityStatus` | `single_select` | `string` | `eq`, `in` | Defaults to `available`; `reserved`/`sold`/`rented` only when permitted |
| `verifiedSeller` | `boolean` | `boolean` | `bool` | Filters `account.verificationStatus = 'approved'` |
| `sellerType` | `single_select` | `string` | `eq`, `in` | `INDIVIDUAL`, `BUSINESS`, `SERVICE_PROVIDER` |
| `hasImages` | `boolean` | `boolean` | `bool` | Listing has ≥ 1 ready `image` media |
| `hasVideo` | `boolean` | `boolean` | `bool` | Listing has ≥ 1 ready `video` media |
| `featured` | `boolean` | `boolean` | `bool` | `promotedUntil > NOW()` or `isPinned = true` |
| `publishedAfter` | `date_range` | `date` | `gte`, `between` | Publication recency (`24h`, `7d`, `30d`, custom) |
| `updatedAfter` | `date_range` | `date` | `gte` | Recently updated listings |

---

## 2. Category-Specific Filter Matrix (All 6 Main Verticals & Subcategories)

### A. Real Estate (`real-estate`)

Strict isolation between **Residential**, **Commercial**, and **Land** subcategories (apartment-only filters never appear on Land).

| Subcategory Slug | Arabic / English | Groups & Filter Keys | Conditional Rules | Category Sort Options |
|---|---|---|---|---|
| `real-estate` (Root) | عقارات / Real Estate | **Transaction**: `listing_kind` (`sale`/`rent`), `property_type` (`apartment`, `villa`, `house`, `studio`, `duplex`, `penthouse`, `land`, `commercial`, `office`, `shop`, `warehouse`), `rental_period` (`daily`, `monthly`, `yearly`)<br>**Specs**: `area_sqm` (`number_range`), `rooms` (`number_range`), `baths` (`number_range`), `finishing` (`single_select`), `furnished` (`boolean`)<br>**Payment**: `payment_method`, `installment_available`, `ready_to_move` | `rooms`, `baths`, `floor`, `furnished` hidden when `property_type = land`; `rental_period` shown only when `listing_kind = rent`; `land_type`, `ownership_status` shown when `property_type = land`; `commercial_license` shown when `property_type IN [commercial, office, shop, warehouse]` | `recommended`, `newest`, `price_asc`, `price_desc`, `price_per_sqm_asc`, `most_viewed` |
| `apartments-for-sale` | شقق للبيع | **Specs**: `property_type` (apartment/duplex/penthouse/studio), `rooms` (1–10), `baths` (1–6), `living_rooms`, `area_sqm` (range), `floor`, `total_floors`, `building_age`, `finishing`, `furnished`<br>**Amenities**: `has_balcony`, `has_elevator`, `has_garage`, `has_security`, `has_ac`, `has_natural_gas`, `has_electricity`, `has_water`, `in_compound`<br>**Payment & Delivery**: `payment_method`, `down_payment`, `installment_available`, `delivery_status` (`ready_to_move`, `under_construction`), `delivery_year`, `ownership_status` | `down_payment` shown when `installment_available = true`; `delivery_year` shown when `delivery_status = under_construction` | `recommended`, `newest`, `price_asc`, `price_desc`, `price_per_sqm_asc` |
| `apartments-for-rent` | شقق للإيجار | **Rental**: `rental_period` (`daily`, `monthly`, `yearly`)<br>**Specs**: `rooms`, `baths`, `area_sqm`, `floor`, `finishing`, `furnished`<br>**Amenities**: `has_balcony`, `has_elevator`, `has_ac`, `has_natural_gas`, `has_security`, `in_compound` | — | `recommended`, `newest`, `price_asc`, `price_desc`, `price_per_sqm_asc` |
| `villas-for-sale` | فلل للبيع | **Specs**: `rooms`, `baths`, `living_rooms`, `area_sqm`, `land_area_sqm`, `building_age`, `finishing`, `furnished`<br>**Amenities**: `has_pool`, `has_garden`, `has_garage`, `has_security`, `in_compound`<br>**Payment**: `payment_method`, `installment_available`, `delivery_status`, `ownership_status` | `down_payment` shown when `installment_available = true` | `recommended`, `newest`, `price_asc`, `price_desc`, `price_per_sqm_asc` |
| `villas-for-rent` | فلل للإيجار | **Rental**: `rental_period`<br>**Specs**: `rooms`, `baths`, `area_sqm`, `land_area_sqm`, `furnished`<br>**Amenities**: `has_pool`, `has_garden`, `has_garage`, `has_security`, `in_compound` | — | `recommended`, `newest`, `price_asc`, `price_desc`, `price_per_sqm_asc` |
| `commercial-units` | محلات ومكاتب تجارية | **Commercial**: `unit_type` (`office`, `shop`, `warehouse`, `clinic`, `showroom`), `area_sqm`, `floor`, `finishing`, `commercial_license` (bool), `has_electricity`, `has_water`, `has_ac`, `has_security`, `payment_method`, `installment_available` | — | `recommended`, `newest`, `price_asc`, `price_desc`, `price_per_sqm_asc` |
| `lands-for-sale` | أراضي للبيع | **Land**: `land_type` (`residential`, `commercial`, `agricultural`, `industrial`), `area_sqm`, `ownership_status`, `has_electricity`, `has_water`, `has_natural_gas`, `payment_method`, `installment_available` | **Zero apartment filters** (`rooms`, `baths`, `floor`, `furnished` excluded) | `recommended`, `newest`, `price_asc`, `price_desc`, `price_per_sqm_asc` |

---

### B. Cars & Automotive (`cars`)

Strict isolation between **Vehicles** and **Auto Spare Parts** (`auto-parts` never receives mileage/seats/doors/transmission).

| Subcategory Slug | Arabic / English | Groups & Filter Keys | Conditional Rules | Category Sort Options |
|---|---|---|---|---|
| `cars` (Root) | السيارات / Cars | **Vehicle**: `vehicle_type` (`car`, `motorcycle`, `truck`, `spare_part`), `brand`, `model` (`dependent_select` on `brand`), `year` (`number_range`), `mileage_km` (`number_range`), `transmission`, `fuel_type`, `condition` | Vehicle specs (`mileage_km`, `transmission`, `fuel_type`, `body_style`) shown when `vehicle_type IN [car, truck]`; `part_type`, `compatible_make` shown only when `vehicle_type = spare_part` | `recommended`, `newest`, `price_asc`, `price_desc`, `year_desc`, `mileage_asc` |
| `cars-for-sale` | سيارات للبيع | **Vehicle Info**: `brand` (`searchable_select`), `model` (`dependent_select` on `brand`), `year` (`number_range` 1980–2027), `trim`, `body_style`, `mileage_km` (`number_range`), `condition`<br>**Technical**: `transmission`, `engine_cc` (`number_range`), `fuel_type`, `horsepower`, `cylinders`, `drive_type`, `seats`, `doors`, `exterior_color` (`color_selector`), `interior_color` (`color_selector`)<br>**History & Financing**: `accident_free` (bool), `original_paint` (bool), `service_history` (bool), `license_valid` (bool), `insured` (bool), `previous_owners`, `origin_type` (`imported`/`local`), `financing_available` (bool), `exchange_available` (bool) | `previous_owners`, `mileage_km`, `accident_free`, `original_paint` shown when `condition != NEW` | `recommended`, `newest`, `price_asc`, `price_desc`, `year_desc`, `mileage_asc` |
| `cars-for-rent` | سيارات للإيجار | **Rental**: `brand`, `model` (`dependent_select`), `year`, `body_style`, `transmission`, `fuel_type`, `rental_rate_period` (`daily`, `weekly`, `monthly`), `with_driver` (bool), `insured` (bool) | — | `recommended`, `newest`, `price_asc`, `price_desc`, `year_desc` |
| `motorcycles` | دراجات نارية وسكوتر | **Specs**: `brand`, `model`, `year`, `engine_cc` (`number_range`), `mileage_km`, `condition`, `exterior_color` | — | `recommended`, `newest`, `price_asc`, `price_desc`, `year_desc`, `mileage_asc` |
| `heavy-trucks` | شاحنات ومعدات ثقيلة | **Specs**: `vehicle_type`, `brand`, `year`, `mileage_km`, `fuel_type`, `engine_cc`, `condition`, `financing_available` | — | `recommended`, `newest`, `price_asc`, `price_desc`, `year_desc` |
| `auto-parts` | قطع غيار وإكسسوارات | **Compatibility**: `compatible_make`, `compatible_model`, `compatible_year` (`number_range`)<br>**Part Details**: `part_type` (`engine`, `body`, `electrical`, `suspension`, `brakes`, `tires`, `interior`, `accessories`), `part_number` (`text`), `part_origin` (`original`, `aftermarket`), `condition` (`NEW`, `USED`), `warranty_available` (bool) | **Zero vehicle-purchase filters** | `recommended`, `newest`, `price_asc`, `price_desc` |

---

### C. Building & Electrical Materials (`building-materials`)

Supports **unit-aware price filtering**: when `unit_of_measure` is selected, price filtering compares listings with matching units (e.g. price per ton vs price per meter vs price per box).

| Subcategory Slug | Arabic / English | Groups & Filter Keys | Conditional Rules | Category Sort Options |
|---|---|---|---|---|
| `building-materials` (Root) | مواد البناء والتوريدات الكهربائية | **Product**: `brand`, `manufacturer`, `material`, `unit_of_measure` (`unit`, `meter`, `kg`, `ton`, `box`, `bag`, `sqm`)<br>**Commercial**: `min_order_qty` (`number_range`), `wholesale_available` (bool), `retail_available` (bool), `bulk_discount` (bool), `delivery_available` (bool), `warranty_available` (bool) | `unit_price_mode` enforces unit compatibility | `recommended`, `newest`, `price_asc`, `price_desc` |
| `steel-rebar` | حديد تسليح | `brand`, `grade` (B400DWR, B500DWR), `thickness_mm`, `length_m`, `weight_kg`, `standard_spec`, `unit_of_measure`, `min_order_tons`, `wholesale_available`, `delivery_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `cement-gypsum` | أسمنت وجبس | `brand`, `cement_type`, `grade`, `weight_kg`, `unit_of_measure`, `min_order_qty`, `wholesale_available`, `delivery_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `bricks-blocks` | طوب وبلوكات | `brick_type`, `material`, `dimensions`, `unit_of_measure`, `min_order_qty`, `wholesale_available`, `delivery_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `electrical-supplies` | أدوات وكابلات كهربائية | `brand`, `item_type`, `voltage_v`, `power_w`, `current_a`, `frequency_hz`, `standard_spec`, `unit_of_measure`, `warranty_available`, `wholesale_available`, `delivery_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `plumbing-pipes` | سباكة ومواسير | `brand`, `pipe_material`, `diameter_mm`, `length_m`, `pressure_rating`, `unit_of_measure`, `warranty_available`, `delivery_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `paints-coatings` | دهانات وعوازل | `brand`, `finish_type`, `color` (`color_selector`), `capacity_liters`, `indoor_outdoor`, `unit_of_measure`, `delivery_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |

---

### D. Appliances, Furniture & Decor (`home-appliances`)

Strict separation between **Appliances** (`electronics-appliances` + children), **Furniture** (`furniture` + children), and **Decor / Lighting / Organization / Smart Home**. Furniture filters never appear on Refrigerators or Washing Machines.

| Subcategory / Branch | Arabic / English | Groups & Filter Keys | Conditional Rules | Category Sort Options |
|---|---|---|---|---|
| `electronics-appliances` (Group) | الأجهزة الكهربائية والمنزلية | `brand`, `product_type`, `condition`, `energy_efficiency` (`A+++`, `A++`, `A+`, `A`, `B`), `color`, `power_watts`, `warranty_years`, `installation_available`, `delivery_available` | `capacity_liters` shown when `product_type = refrigerator`; `load_capacity_kg`, `loading_type` shown when `product_type = washing_machine` | `recommended`, `newest`, `price_asc`, `price_desc` |
| `refrigerators-freezers` | ثلاجات وديب فريزر | `brand`, `model`, `capacity_liters` (`number_range`), `energy_efficiency`, `color`, `condition`, `warranty_years`, `delivery_available`, `installation_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `washing-machines` | غسالات ومجففات | `brand`, `model`, `load_capacity_kg` (`number_range`), `loading_type` (`front`, `top`), `energy_efficiency`, `color`, `condition`, `warranty_years`, `installation_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `cookers-ovens` | أفران وبوتاجازات | `brand`, `burners_count`, `fuel_source` (`gas`, `electric`, `dual`), `dimensions`, `color`, `condition`, `warranty_years`, `installation_available` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `tvs-audio` | شاشات وأجهزة صوتية | `brand`, `screen_size_inches` (`number_range`), `resolution` (`HD`, `FHD`, `4K`, `8K`), `smart_tv` (bool), `condition`, `warranty_years` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `small-appliances` | أجهزة مطبخ صغيرة | `brand`, `product_type`, `power_watts`, `color`, `condition`, `warranty_years` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `furniture` & `furniture-decor` | الأثاث / قطع أثاث | `furniture_category`, `room_type` (`living`, `bedroom`, `dining`, `office`, `outdoor`, `kids`), `material` (`wood`, `metal`, `fabric`, `leather`, `mdf`, `marble`), `style` (`modern`, `classic`, `minimalist`, `industrial`), `color` (`color_selector`), `dimensions`, `pieces_count`, `condition`, `custom_made` (bool), `delivery_available` | **Zero appliance specs** | `recommended`, `newest`, `price_asc`, `price_desc` |
| `home-decor`, `lighting`, `kitchen-dining`, `home-organization`, `smart-home`, `home-accessories` | الديكور / الإضاءة / التنظيم / المنزل الذكي | `decor_type`, `style`, `material`, `color` (`color_selector`), `size`, `indoor_outdoor` (`indoor`, `outdoor`, `both`), `handmade` (bool), `condition` | — | `recommended`, `newest`, `price_asc`, `price_desc` |

---

### E. Fashion & Accessories (`fashion`)

Supports multi-size and multi-color variants plus size system awareness (`EU`, `US`, `UK`, `INTL`).

| Subcategory Slug | Arabic / English | Groups & Filter Keys | Conditional Rules | Category Sort Options |
|---|---|---|---|---|
| `fashion` (Root) | الملابس والأزياء | `fashion_type` (`clothing`, `shoes`, `accessories`), `gender` (`men`, `women`, `unisex`, `kids`), `brand`, `size_system`, `size` (`size_selector`), `color` (`color_selector`), `material`, `condition` | `shoe_size` shown when `fashion_type = shoes`; `fit`, `pattern`, `season` shown when `fashion_type = clothing` | `recommended`, `newest`, `price_asc`, `price_desc`, `most_viewed`, `most_favorited` |
| `mens-clothing` / `womens-clothing` | ملابس رجالية / حريمية | `clothing_type`, `brand`, `size_system` (`INTL`, `EU`, `US`, `UK`), `size` (`size_selector`, multi-select), `color` (`color_selector`, multi-select), `material`, `pattern`, `season` (`summer`, `winter`, `all_season`), `fit` (`slim`, `regular`, `oversized`), `condition` | — | `recommended`, `newest`, `price_asc`, `price_desc`, `most_viewed` |
| `kids-clothing` | ملابس أطفال | `age_group` (`0-2`, `3-5`, `6-9`, `10-14`), `gender` (`boys`, `girls`, `unisex`), `clothing_type`, `color`, `material`, `season`, `condition` | — | `recommended`, `newest`, `price_asc`, `price_desc` |
| `shoes-footwear` | أحذية وحقائب | `shoe_type` (`sneakers`, `formal`, `boots`, `sandals`, `heels`, `bags`), `gender`, `brand`, `size_system` (`EU`, `US`, `UK`), `shoe_size` (`size_selector`, multi-select), `color` (`color_selector`), `material`, `condition` | `shoe_size` hidden when `shoe_type = bags` | `recommended`, `newest`, `price_asc`, `price_desc`, `most_viewed` |
| `watches-accessories` | ساعات وإكسسوارات | `item_type` (`watch`, `sunglasses`, `jewelry`, `belt`, `wallet`, `bag`), `gender`, `brand`, `material`, `color`, `style`, `condition` | — | `recommended`, `newest`, `price_asc`, `price_desc` |

---

### F. Services & Engineering (`services`)

No `condition` filter; focuses on provider expertise, pricing model, delivery mode, and availability.

| Subcategory Slug | Arabic / English | Groups & Filter Keys | Conditional Rules | Category Sort Options |
|---|---|---|---|---|
| `services` (Root) | الخدمات المنزلية والهندسية | **Service**: `service_category`, `service_type`, `specialization`, `service_mode` (`on_site`, `remote`, `both`), `emergency_service` (bool), `appointment_available` (bool), `warranty_available` (bool)<br>**Pricing**: `pricing_model` (`fixed`, `starting_from`, `hourly`, `daily`, `per_project`, `negotiable`)<br>**Provider**: `provider_type` (`individual`, `company`, `engineering_office`), `experience_years` (`number_range`), `portfolio_available` (bool) | — | `recommended`, `newest`, `price_asc`, `price_desc`, `experience_desc`, `most_viewed` |
| `ac-maintenance` | صيانة وتكييف | `service_type` (`installation`, `repair`, `cleaning`, `freon_refill`), `pricing_model`, `experience_years`, `emergency_service`, `warranty_available`, `service_mode` | — | `recommended`, `newest`, `price_asc`, `experience_desc` |
| `interior-design-finishing` | تشطيبات وديكور هندسي | `package_type` (`turnkey`, `design_only`, `supervision`, `partial`), `specialization`, `meter_price_start` (`number_range`), `pricing_model`, `experience_years`, `portfolio_available`, `warranty_available` | — | `recommended`, `newest`, `price_asc`, `experience_desc` |
| `electrical-services` | خدمات كهرباء | `service_type`, `emergency_service`, `pricing_model`, `experience_years`, `warranty_available` | — | `recommended`, `newest`, `price_asc`, `experience_desc` |
| `plumbing-services` | سباكة وصيانة صحية | `service_type`, `emergency_service`, `pricing_model`, `experience_years`, `warranty_available` | — | `recommended`, `newest`, `price_asc`, `experience_desc` |
| `carpentry-furniture` | نجارة وتركيبات | `service_type`, `pricing_model`, `experience_years`, `portfolio_available`, `warranty_available` | — | `recommended`, `newest`, `price_asc`, `experience_desc` |
| `moving-transport` | نقل عفش ومعدات | `has_winch` (bool), `packing_included` (bool), `pricing_model`, `emergency_service`, `experience_years` | — | `recommended`, `newest`, `price_asc`, `experience_desc` |
