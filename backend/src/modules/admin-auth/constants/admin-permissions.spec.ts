import {
  ADMIN_PERMISSIONS,
  ADMIN_PERMISSION_CATALOG,
  INITIAL_ADMIN_ROLES,
} from './admin-permissions.constant';

describe('Admin Commerce RBAC Matrix (Phase 3)', () => {
  const roleByName = (name: string) => {
    const role = INITIAL_ADMIN_ROLES.find((r) => r.name === name);
    expect(role).toBeDefined();
    return new Set(role!.permissions);
  };

  it('has unique permission keys across the entire catalog', () => {
    const keys = ADMIN_PERMISSION_CATALOG.map((p) => p.key);
    expect(new Set(keys).size).toBe(keys.length);
  });

  it('grants super_admin all commerce and settings permissions', () => {
    const perms = roleByName('super_admin');
    for (const key of [
      'orders.read',
      'orders.hold',
      'orders.cancel',
      'orders.override',
      'payments.read',
      'payments.review',
      'payments.refund',
      'disputes.read',
      'disputes.manage',
      'shipping.manage',
      'settings.update',
    ]) {
      expect(perms.has(key)).toBe(true);
      expect(ADMIN_PERMISSIONS).toContain(key);
    }
  });

  it('enforces Finance role boundaries (view orders + review payments, no hold/cancel/disputes.manage/settings.update)', () => {
    const perms = roleByName('finance');
    expect(perms.has('orders.read')).toBe(true);
    expect(perms.has('payments.read')).toBe(true);
    expect(perms.has('payments.review')).toBe(true);
    expect(perms.has('payments.refund')).toBe(true);

    expect(perms.has('orders.hold')).toBe(false);
    expect(perms.has('orders.cancel')).toBe(false);
    expect(perms.has('disputes.manage')).toBe(false);
    expect(perms.has('settings.update')).toBe(false);
  });

  it('enforces Operations role boundaries (view/hold/cancel orders + disputes + shipping, no payment review/settings.update)', () => {
    const perms = roleByName('operations_manager');
    expect(perms.has('orders.read')).toBe(true);
    expect(perms.has('orders.hold')).toBe(true);
    expect(perms.has('orders.cancel')).toBe(true);
    expect(perms.has('disputes.manage')).toBe(true);
    expect(perms.has('shipping.manage')).toBe(true);

    expect(perms.has('payments.review')).toBe(false);
    expect(perms.has('payments.refund')).toBe(false);
    expect(perms.has('settings.update')).toBe(false);
  });

  it('enforces Customer Support role boundaries (view orders + manage disputes only)', () => {
    const perms = roleByName('customer_support');
    expect(perms.has('orders.read')).toBe(true);
    expect(perms.has('disputes.read')).toBe(true);
    expect(perms.has('disputes.manage')).toBe(true);

    expect(perms.has('orders.hold')).toBe(false);
    expect(perms.has('orders.cancel')).toBe(false);
    expect(perms.has('payments.review')).toBe(false);
    expect(perms.has('settings.update')).toBe(false);
  });
});
