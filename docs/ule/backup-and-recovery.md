# ULE Backup & Recovery Runbook

## Backup
- Follow Deal One's existing PostgreSQL backup scripts in `scripts/` before any migration or bulk template/attribute import.
- ULE configuration tables (`ule_*`) are standard PostgreSQL tables and are included automatically in `pg_dump` / managed snapshots.
- Redis caches (`ule:*`) are ephemeral and reconstruct automatically from PostgreSQL; they do not require backup.

## Recovery
- **Accidental Template Publish**: Use `POST /api/v1/admin/ule/templates/:id/rollback` (or Admin `/ule` UI) to restore any prior `UlePageTemplateVersion` immediately.
- **Stale Cache**: Flush ULE keys safely via Redis pattern `ule:*` (`delByPattern`) without impacting BullMQ queues (`REDIS_QUEUE_URL`).
- **Database Restore**: Restore PostgreSQL snapshot to an isolated staging instance first, verify row counts and `AuditLog` integrity, then promote.
