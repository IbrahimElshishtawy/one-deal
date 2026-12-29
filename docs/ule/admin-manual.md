# ULE Admin Manual (`admin-web`)

## Access & RBAC
- Route: `/ule` (`UleManagementPage`), gated by `PagePermissionGuard` (`listing_templates.view` | `listing_attributes.manage` | `listing_actions.manage`).
- Granular UI controls are wrapped in `PermissionGate` (`listing_templates.update`, `listing_templates.publish`, `listing_templates.rollback`, `listing_actions.manage`).
- New ULE permissions are **not** auto-granted to existing staff roles; assign them explicitly in `/roles`.

## Tabs & Operations
1. **Overview**: Live counts of sections, templates (Published/Draft/Archived), attribute groups/definitions, action policies, and recent `AuditLog` entries.
2. **Template Builder**: Select a section, edit draft slots using whitelisted components only (`ULE_ALLOWED_COMPONENTS`), reorder/add/remove slots, save Draft, Publish (archives previous version and invalidates Redis), or Rollback to a prior version.
3. **Dynamic Attributes**: View section-isolated attribute definitions, types, required status, and version numbers.
4. **Action Policies**: Toggle section action policies with strict `Action ↔ Workflow` compatibility enforcement. Displays an explicit notice that actions create `CommerceTransaction` in `INITIATED` state for Transaction Center completion.
