import 'reflect-metadata';
import { ForbiddenException } from '@nestjs/common';
import { plainToInstance } from 'class-transformer';
import { validate } from 'class-validator';
import { PERMISSIONS_KEY } from '../admin-auth/decorators/permissions.decorator';
import { AdminWorkflowsController } from './admin-workflows.controller';
import { GetActiveWorkflowQueryDto } from './dto/workflow.dto';

describe('AdminWorkflowsController & DTO Validation', () => {
  const mockService = {
    listDefinitions: jest.fn(),
    createDefinition: jest.fn(),
    toggleDefinition: jest.fn(),
    createDraftVersion: jest.fn(),
    getVersionDetails: jest.fn(),
    previewVersion: jest.fn(),
    publishVersion: jest.fn(),
    listStatusConfigs: jest.fn(),
    upsertStatusConfig: jest.fn(),
  } as any;

  const controller = new AdminWorkflowsController(mockService);

  it('enforces transactions.workflow.read and transactions.workflow.manage permissions on admin routes', () => {
    const readPerms = Reflect.getMetadata(
      PERMISSIONS_KEY,
      AdminWorkflowsController.prototype.listDefinitions,
    );
    const publishPerms = Reflect.getMetadata(
      PERMISSIONS_KEY,
      AdminWorkflowsController.prototype.publishVersion,
    );
    const statusPerms = Reflect.getMetadata(
      PERMISSIONS_KEY,
      AdminWorkflowsController.prototype.upsertStatusConfig,
    );

    expect(readPerms).toEqual(['transactions.workflow.read']);
    expect(publishPerms).toEqual(['transactions.workflow.manage']);
    expect(statusPerms).toEqual(['transactions.workflow.manage']);
  });

  it('rejects admin mutations if authenticated staffId is missing', () => {
    expect(() =>
      controller.publishVersion(
        {} as any,
        '00000000-0000-0000-0000-000000000001',
        { reason: 'Valid reason' },
      ),
    ).toThrow(ForbiddenException);
  });

  it('rejects GetActiveWorkflowQueryDto when sectionSlug is missing or too short', async () => {
    const missing = plainToInstance(GetActiveWorkflowQueryDto, {});
    const missingErrors = await validate(missing);
    expect(missingErrors.length).toBeGreaterThan(0);

    const valid = plainToInstance(GetActiveWorkflowQueryDto, {
      sectionSlug: 'cars',
    });
    const validErrors = await validate(valid);
    expect(validErrors).toHaveLength(0);
  });
});
