# ULE Templates & Dynamic Attributes

## 1. Whitelisted Components (`ULE_ALLOWED_COMPONENTS`)
Arbitrary HTML, JavaScript, CSS, or React components are strictly forbidden. Templates may only reference whitelisted keys:
- **Core**: `listing_header`, `media_gallery`, `basic_info`, `pricing_block`, `availability_block`, `dynamic_attributes`, `seller_card`, `reviews_summary`, `delivery_fulfillment`, `related_listings`, `sticky_action_bar`.
- **Section-Specific**: `real_estate_specs`, `real_estate_map_amenities`, `real_estate_viewings`, `appliances_tech_specs`, `appliances_warranty_installment`, `services_packages_scope`, `services_booking_calendar`, `building_materials_bulk_pricing`, `cars_vehicle_specs`, `cars_inspection_financing`, `fashion_size_variants`, `fashion_return_policy`.

## 2. Template Lifecycle
`Create (DRAFT v1)` → `Save Draft (DRAFT vN)` → `Validate Whitelist` → `Publish (archives previous PUBLISHED version, invalidates Redis ule:config:section:{slug})` → `Rollback (restores any prior version, logs AuditLog, invalidates Redis)`.

## 3. Dynamic Attributes (15 Types)
Supported and validated in `UleAttributeValidatorService`:
`TEXT`, `LONG_TEXT`, `NUMBER`, `DECIMAL`, `BOOLEAN`, `SINGLE_SELECT`, `MULTI_SELECT`, `DATE`, `DATE_RANGE`, `MEASUREMENT`, `DIMENSIONS`, `LOCATION`, `FILE`, `IMAGE`, `URL`.
- Supports `validationRulesJson` (`min`, `max`, `minLength`, `maxLength`, `pattern`, `allowedUnits`), `allowedValuesJson`, and conditional `visibilityRulesJson` (`eq`, `neq`, `in`, `notIn`, `exists`, `gt`, `lt`).
