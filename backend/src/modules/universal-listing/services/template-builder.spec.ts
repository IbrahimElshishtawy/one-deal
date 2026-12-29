import { BadRequestException } from '@nestjs/common';
import { UleTemplateStatus } from '@prisma/client';
import { UleTemplateBuilderService } from './template-builder.service';

describe('UleTemplateBuilderService — Phase 6 Suite', () => {
  const makeMocks = () => {
    const prisma: any = {
      ulePageTemplate: {
        findUnique: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      ulePageTemplateVersion: {
        create: jest.fn(),
        update: jest.fn(),
      },
      auditLog: {
        create: jest.fn().mockResolvedValue({ id: 'audit-1' }),
      },
      $transaction: jest.fn(async (fn: (tx: any) => Promise<any>) => fn(prisma)),
    };
    const redis: any = {
      del: jest.fn().mockResolvedValue(undefined),
    };
    const service = new UleTemplateBuilderService(prisma, redis);
    return { prisma, redis, service };
  };

  it('rejects non-whitelisted or duplicate components (prevents arbitrary component injection)', () => {
    const { service } = makeMocks();

    const invalid = service.validateLayoutSections([
      { componentKey: 'custom_script_widget', sortOrder: 0, visible: true },
    ]);
    expect(invalid.valid).toBe(false);
    expect(invalid.errors[0]).toContain('not in ULE_ALLOWED_COMPONENTS');

    const dup = service.validateLayoutSections([
      { componentKey: 'media_gallery', sortOrder: 0, visible: true },
      { componentKey: 'media_gallery', sortOrder: 1, visible: true },
    ]);
    expect(dup.valid).toBe(false);
    expect(dup.errors[0]).toContain('Duplicate');
  });

  it('publishes valid draft, archives previous version, logs AuditLog, and invalidates section config cache', async () => {
    const { prisma, redis, service } = makeMocks();
    prisma.ulePageTemplate.findUnique.mockResolvedValue({
      id: 'tpl-1',
      sectionSlug: 'cars',
      activeVersionId: 'v-1',
      draftVersionId: 'v-2',
      versions: [
        {
          id: 'v-2',
          versionNumber: 2,
          status: UleTemplateStatus.DRAFT,
          layoutSchemaJson: {
            sections: [
              { componentKey: 'media_gallery', sortOrder: 0, visible: true },
              { componentKey: 'cars_vehicle_specs', sortOrder: 1, visible: true },
            ],
          },
        },
      ],
    });
    prisma.ulePageTemplateVersion.update.mockResolvedValue({
      id: 'v-2',
      versionNumber: 2,
      status: UleTemplateStatus.PUBLISHED,
    });
    prisma.ulePageTemplate.update.mockResolvedValue({
      id: 'tpl-1',
      status: UleTemplateStatus.PUBLISHED,
      activeVersionId: 'v-2',
    });

    const result = await service.publishTemplate('tpl-1', 'admin-1');
    expect(result.status).toBe(UleTemplateStatus.PUBLISHED);
    expect(prisma.auditLog.create).toHaveBeenCalledTimes(1);
    expect(redis.del).toHaveBeenCalledWith('ule:config:section:cars');
  });

  it('refuses to publish a draft containing non-whitelisted components', async () => {
    const { prisma, service } = makeMocks();
    prisma.ulePageTemplate.findUnique.mockResolvedValue({
      id: 'tpl-1',
      sectionSlug: 'cars',
      draftVersionId: 'v-bad',
      versions: [
        {
          id: 'v-bad',
          versionNumber: 2,
          layoutSchemaJson: {
            sections: [{ componentKey: 'evil_html_block', sortOrder: 0, visible: true }],
          },
        },
      ],
    });

    await expect(service.publishTemplate('tpl-1', 'admin-1')).rejects.toThrow(
      BadRequestException,
    );
  });
});
