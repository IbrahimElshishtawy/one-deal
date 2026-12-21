import { ForbiddenException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { GUARDS_METADATA } from '@nestjs/common/constants';
import { AdminCommerceController } from './admin-commerce.controller';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { PERMISSIONS_KEY } from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';

describe('AdminCommerceController (Phase 2)', () => {
  let controller: AdminCommerceController;
  let service: Record<string, jest.Mock>;
  let reflector: Reflector;

  const staff: AuthenticatedStaff = {
    staffId: 'staff-001',
    email: 'admin@dealone.test',
    role: 'OPERATIONS_ADMIN',
    permissions: ['orders.read', 'orders.hold'],
  } as AuthenticatedStaff;

  beforeEach(() => {
    service = {
      getLiveOverview: jest.fn().mockResolvedValue({ totalTransactions: 5 }),
      listTransactions: jest.fn().mockResolvedValue({ data: [], meta: {} }),
      getTransactionDetails: jest.fn().mockResolvedValue({ transaction: {}, auditTrail: [] }),
      performAdminAction: jest.fn().mockResolvedValue({ id: 'tx-1', isOnHold: true }),
    };
    controller = new AdminCommerceController(service as any);
    reflector = new Reflector();
  });

  it('enforces AdminJwtAuthGuard and PermissionsGuard with granular permissions', () => {
    const guards = Reflect.getMetadata(GUARDS_METADATA, AdminCommerceController);
    expect(guards).toEqual(
      expect.arrayContaining([AdminJwtAuthGuard, PermissionsGuard]),
    );
    expect(
      reflector.get<string[]>(
        PERMISSIONS_KEY,
        AdminCommerceController.prototype.getOverview,
      ),
    ).toEqual(['orders.read']);
    expect(
      reflector.get<string[]>(
        PERMISSIONS_KEY,
        AdminCommerceController.prototype.performAction,
      ),
    ).toEqual(['orders.hold']);
  });

  it('passes staff.staffId and x-request-id to performAdminAction and rejects missing staffId', async () => {
    await controller.performAction(
      staff,
      'tx-1',
      { action: 'HOLD', reason: 'Investigating buyer dispute' },
      'req-xyz-123',
    );
    expect(service.performAdminAction).toHaveBeenCalledWith(
      'staff-001',
      'tx-1',
      { action: 'HOLD', reason: 'Investigating buyer dispute' },
      'req-xyz-123',
    );

    expect(() =>
      controller.performAction(
        { ...staff, staffId: null } as any,
        'tx-1',
        { action: 'HOLD', reason: 'Investigating buyer dispute' },
      ),
    ).toThrow(ForbiddenException);
  });
});
