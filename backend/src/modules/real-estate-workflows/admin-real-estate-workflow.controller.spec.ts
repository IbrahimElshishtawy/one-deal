import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { GUARDS_METADATA } from '@nestjs/common/constants';
import { AdminRealEstateWorkflowController } from './admin-real-estate-workflow.controller';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { PERMISSIONS_KEY } from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';

describe('AdminRealEstateWorkflowController (P0-01 RBAC)', () => {
  let controller: AdminRealEstateWorkflowController;
  let service: {
    getAdminDashboardStats: jest.Mock;
    listAdminOperations: jest.Mock;
    getByIdForUser: jest.Mock;
    transitionWorkflow: jest.Mock;
  };
  let reflector: Reflector;
  let permissionsGuard: PermissionsGuard;

  const authorizedStaff: AuthenticatedStaff = {
    staffId: 'staff-uuid-001',
    email: 'ops@dealone.test',
    role: 'OPERATIONS_ADMIN',
    permissions: ['orders.read', 'orders.hold'],
  } as AuthenticatedStaff;

  const readOnlyStaff: AuthenticatedStaff = {
    staffId: 'staff-uuid-002',
    email: 'viewer@dealone.test',
    role: 'SUPPORT_VIEWER',
    permissions: ['orders.read'],
  } as AuthenticatedStaff;

  beforeEach(() => {
    service = {
      getAdminDashboardStats: jest.fn().mockResolvedValue({ total: 10 }),
      listAdminOperations: jest.fn().mockResolvedValue({ data: [], meta: {} }),
      getByIdForUser: jest.fn().mockResolvedValue({ id: 'wf-1' }),
      transitionWorkflow: jest.fn().mockResolvedValue({ id: 'wf-1', status: 'CANCELLED' }),
    };
    controller = new AdminRealEstateWorkflowController(service as any);
    reflector = new Reflector();
    permissionsGuard = new PermissionsGuard(reflector);
  });

  it('enforces AdminJwtAuthGuard and PermissionsGuard at controller level', () => {
    const guards = Reflect.getMetadata(
      GUARDS_METADATA,
      AdminRealEstateWorkflowController,
    );
    expect(guards).toEqual(
      expect.arrayContaining([AdminJwtAuthGuard, PermissionsGuard]),
    );
  });

  it('requires orders.read on read endpoints and orders.hold on adminTransition', () => {
    expect(
      reflector.get<string[]>(
        PERMISSIONS_KEY,
        AdminRealEstateWorkflowController.prototype.getStats,
      ),
    ).toEqual(['orders.read']);
    expect(
      reflector.get<string[]>(
        PERMISSIONS_KEY,
        AdminRealEstateWorkflowController.prototype.list,
      ),
    ).toEqual(['orders.read']);
    expect(
      reflector.get<string[]>(
        PERMISSIONS_KEY,
        AdminRealEstateWorkflowController.prototype.getById,
      ),
    ).toEqual(['orders.read']);
    expect(
      reflector.get<string[]>(
        PERMISSIONS_KEY,
        AdminRealEstateWorkflowController.prototype.adminTransition,
      ),
    ).toEqual(['orders.hold']);
  });

  it('allows authorized admin and denies unauthorized/missing-permission staff via PermissionsGuard', () => {
    const makeCtx = (handler: Function, staff?: AuthenticatedStaff) =>
      ({
        getHandler: () => handler,
        getClass: () => AdminRealEstateWorkflowController,
        switchToHttp: () => ({ getRequest: () => ({ user: staff }) }),
      }) as any;

    expect(
      permissionsGuard.canActivate(
        makeCtx(
          AdminRealEstateWorkflowController.prototype.adminTransition,
          authorizedStaff,
        ),
      ),
    ).toBe(true);

    expect(() =>
      permissionsGuard.canActivate(
        makeCtx(
          AdminRealEstateWorkflowController.prototype.adminTransition,
          readOnlyStaff,
        ),
      ),
    ).toThrow(ForbiddenException);

    expect(() =>
      permissionsGuard.canActivate(
        makeCtx(
          AdminRealEstateWorkflowController.prototype.getStats,
          undefined,
        ),
      ),
    ).toThrow(ForbiddenException);
  });

  it('passes authenticated staff.staffId as actorId for audit identity', async () => {
    await controller.getById(authorizedStaff, 'wf-uuid-1');
    expect(service.getByIdForUser).toHaveBeenCalledWith(
      'staff-uuid-001',
      'wf-uuid-1',
      true,
    );

    const dto = { toStatus: 'CANCELLED', reason: 'Dispute resolved' } as any;
    await controller.adminTransition(authorizedStaff, 'wf-uuid-1', dto);
    expect(service.transitionWorkflow).toHaveBeenCalledWith(
      'staff-uuid-001',
      'wf-uuid-1',
      dto,
      true,
    );
  });

  it('propagates invalid workflow transition errors from service', async () => {
    service.transitionWorkflow.mockRejectedValueOnce(
      new BadRequestException('Invalid workflow transition'),
    );
    await expect(
      controller.adminTransition(authorizedStaff, 'wf-uuid-1', {
        toStatus: 'COMPLETED',
      } as any),
    ).rejects.toThrow(BadRequestException);
  });
});
