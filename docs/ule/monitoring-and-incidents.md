# ULE Monitoring, Alerting & Incident Response

## Key Signals to Monitor
- **API Latency & Errors**: `GET /api/v1/universal-listings/:id/details`, `GET /search`, `POST /:id/actions/:actionType/execute` (watch for spikes in `409 Conflict`, `403 Forbidden`, or `5xx`).
- **Redis Health**: `RedisService` cache client health (`ule:*` hit rate). Note: Redis outage degrades gracefully to PostgreSQL without bypassing authorization.
- **PostgreSQL**: Query latency on `listings` and `listing_attributes` (`EXPLAIN ANALYZE` on Staging with production-scale data).
- **Audit Logs**: Monitor `ULE_TEMPLATE_PUBLISH`, `ULE_TEMPLATE_ROLLBACK`, and `ULE_ACTION_POLICY_UPSERT` in `audit_logs`.

## Incident Response & Troubleshooting
- **Broken Section Layout**: Roll back the section's `UlePageTemplate` in Admin `/ule` (invalidates `ule:config:section:{slug}` immediately).
- **Suspended Listing Still Visible**: `UniversalListingDetailsService` checks DB status on every read; if reported, verify `isAdminSuspended` / `publicationStatus` in `listings` and check `ListingsCacheService` logs.
- **Action Execution 409 Conflict**: Expected on parallel duplicate clicks or last-unit stock race; client should retry with a new idempotency key only if not already created.
