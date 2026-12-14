import {
  BadRequestException,
  Controller,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { FastifyRequest } from 'fastify';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
} from '../admin-auth/decorators/permissions.decorator';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { MediaService } from './media.service';

const ALLOWED_FOLDERS = new Set([
  'onboarding',
  'banners',
  'shortcuts',
  'cms',
  'welcome',
]);

@ApiTags('Admin Media')
@Controller('admin/media')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@ApiBearerAuth('BearerAuth')
export class AdminMediaController {
  constructor(
    private readonly mediaService: MediaService,
    private readonly securityAudit: SecurityAuditService,
  ) {}

  @Post('upload')
  @AnyPermissions(
    'cms.manage',
    'cms.create',
    'cms.update',
    'mobile_config.update',
    'ad_placements.manage',
    'ad_placements.update',
  )
  @ApiOperation({
    summary:
      'Upload an image for CMS (Onboarding, Banners, Shortcuts) with magic-bytes validation',
  })
  async uploadCmsImage(
    @Req() req: FastifyRequest,
    @CurrentStaff('id') staffId: string,
    @Query('folder') folder = 'cms',
  ) {
    const safeFolder = ALLOWED_FOLDERS.has(folder) ? folder : 'cms';
    const contentType = String(req.headers['content-type'] || '')
      .split(';')[0]
      .trim()
      .toLowerCase();

    const body = req.body;
    if (!Buffer.isBuffer(body) || body.length === 0) {
      throw new BadRequestException(
        'Expected raw image binary body with Content-Type image/jpeg, image/png, or image/webp.',
      );
    }

    const result = await this.mediaService.uploadCmsImageBuffer({
      buffer: body,
      contentType,
      folder: safeFolder,
      staffId,
    });

    await this.securityAudit.logEvent({
      action: 'ADMIN_MEDIA_UPLOADED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'CmsMedia',
      targetId: result.storageKey,
      ipAddress: req.ip,
      userAgent: req.headers['user-agent'],
      metadata: {
        folder: safeFolder,
        contentType: result.contentType,
        sizeBytes: result.sizeBytes,
        sha256: result.sha256,
      },
    });

    return result;
  }
}
