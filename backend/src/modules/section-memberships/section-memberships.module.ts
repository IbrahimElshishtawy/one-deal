import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { SectionsController } from './sections.controller';
import { MeMembershipsController } from './me-memberships.controller';
import { MembershipApplicationsController } from './membership-applications.controller';
import { AdminMembershipsController } from './admin-memberships.controller';
import { SectionMembershipsService } from './section-memberships.service';
import { SectionMembershipSeedService } from './section-membership-seed.service';
import { SectionPermissionGuard } from './guards/section-permission.guard';

@Module({
  imports: [PrismaModule, AdminAuthModule],
  controllers: [
    SectionsController,
    MeMembershipsController,
    MembershipApplicationsController,
    AdminMembershipsController,
  ],
  providers: [
    SectionMembershipsService,
    SectionMembershipSeedService,
    SectionPermissionGuard,
  ],
  exports: [SectionMembershipsService, SectionPermissionGuard],
})
export class SectionMembershipsModule {}
