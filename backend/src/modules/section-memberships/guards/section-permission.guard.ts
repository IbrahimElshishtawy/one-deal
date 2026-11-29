import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AuthenticatedUser } from '../../auth/decorators/current-user.decorator';
import {
  SECTION_PERMISSION_META_KEY,
  SectionPermissionRequirement,
} from '../decorators/require-section-permission.decorator';
import { SectionMembershipsService } from '../section-memberships.service';

@Injectable()
export class SectionPermissionGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly membershipsService: SectionMembershipsService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const reqMeta = this.reflector.getAllAndOverride<SectionPermissionRequirement>(
      SECTION_PERMISSION_META_KEY,
      [context.getHandler(), context.getClass()],
    );
    if (!reqMeta) {
      return true;
    }

    const request = context.switchToHttp().getRequest();
    const user = request.user as AuthenticatedUser | undefined;
    if (!user?.id) {
      throw new UnauthorizedException('Authentication required');
    }

    if (user.actorType === 'staff' || user.role === 'SUPER_ADMIN') {
      return true;
    }

    const sectionSlug =
      request.params?.[reqMeta.sectionParam ?? 'sectionSlug'] ??
      request.params?.slug ??
      request.body?.[reqMeta.sectionBodyField ?? 'sectionSlug'] ??
      request.query?.sectionSlug;

    if (!sectionSlug || typeof sectionSlug !== 'string') {
      throw new ForbiddenException({
        code: 'SECTION_CONTEXT_REQUIRED',
        message: 'Target marketplace section is required for this operation.',
      });
    }

    await this.membershipsService.assertUserHasSectionPermission(
      user.id,
      sectionSlug,
      reqMeta.permission,
    );
    return true;
  }
}
